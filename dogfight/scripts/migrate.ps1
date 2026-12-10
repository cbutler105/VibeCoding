param(
    [switch] $VerifyOnly,
    [switch] $CleanupOnly
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Set-Location (Split-Path $PSScriptRoot -Parent)

function Invoke-Checked {
    param([string] $Command, [string[]] $Arguments)
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Command failed with exit code $LASTEXITCODE." }
}

$firewallName = "gh-$env:GITHUB_RUN_ID-$env:GITHUB_RUN_ATTEMPT"
function Remove-RunnerFirewall {
    param($Values)
    $rules = Invoke-Checked az @('sql', 'server', 'firewall-rule', 'list',
        '--resource-group', $Values.AZURE_RESOURCE_GROUP, '--server', $Values.SQL_SERVER_NAME,
        '--output', 'json') | ConvertFrom-Json
    if ($rules | Where-Object { $_.name -eq $firewallName }) {
        Invoke-Checked az @('sql', 'server', 'firewall-rule', 'delete',
            '--resource-group', $Values.AZURE_RESOURCE_GROUP, '--server', $Values.SQL_SERVER_NAME,
            '--name', $firewallName, '--output', 'none')
    }
}

if ($CleanupOnly) {
    $values = Invoke-Checked azd @('env', 'get-values', '--output', 'json') | ConvertFrom-Json
    Remove-RunnerFirewall $values
    return
}

New-Item -ItemType Directory -Force artifacts | Out-Null
$generated = Join-Path $PWD 'artifacts/database.generated.sql'
$reviewed = Join-Path $PWD 'infra/migrations/database.sql'
Invoke-Checked dotnet @('ef', 'migrations', 'script', '--idempotent',
    '--project', 'src/Dogfight.Infrastructure', '--startup-project', 'src/Dogfight.Api',
    '--output', $generated)

foreach ($file in @($generated, $reviewed)) {
    if (-not (Test-Path $file)) { throw "Missing reviewed migration input: $file" }
}
$normalized = Join-Path $PWD 'artifacts/database.reviewed.sql'
$utf8 = New-Object System.Text.UTF8Encoding $false
[IO.File]::WriteAllText($generated, [IO.File]::ReadAllText($generated).Replace("`r`n", "`n"), $utf8)
[IO.File]::WriteAllText($normalized, [IO.File]::ReadAllText($reviewed).Replace("`r`n", "`n"), $utf8)
if ((Get-FileHash $generated -Algorithm SHA256).Hash -ne (Get-FileHash $normalized -Algorithm SHA256).Hash) {
    throw 'Generated EF SQL differs from reviewed infra/migrations/database.sql. Regenerate and review it in a PR.'
}
if ($VerifyOnly) { return }

Invoke-Checked node @('scripts/deployment-gate.mjs')
if (-not $env:GITHUB_RUN_ID -or -not $env:GITHUB_RUN_ATTEMPT) {
    throw 'Automated migrations require a GitHub deployment run. Use the reviewed runbook for recovery.'
}
$values = Invoke-Checked azd @('env', 'get-values', '--output', 'json') | ConvertFrom-Json
foreach ($name in @('SQL_SERVER_FQDN', 'SQL_DATABASE_NAME', 'SQL_SERVER_NAME', 'AZURE_RESOURCE_GROUP')) {
    if (-not $values.$name) { throw "Missing $name in provisioned environment." }
}
Invoke-Checked dotnet @('ef', 'migrations', 'bundle',
    '--project', 'src/Dogfight.Infrastructure', '--startup-project', 'src/Dogfight.Api',
    '--output', 'artifacts/efbundle', '--force')
$runnerIp = (Invoke-RestMethod -Uri 'https://api.ipify.org').Trim()
$parsedIp = $null
if (-not [Net.IPAddress]::TryParse($runnerIp, [ref] $parsedIp) -or
    $parsedIp.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork -or $runnerIp -eq '0.0.0.0') {
    throw 'Cannot determine an explicit IPv4 address for the deployment runner.'
}
try {
    Invoke-Checked az @('sql', 'server', 'firewall-rule', 'create',
        '--resource-group', $values.AZURE_RESOURCE_GROUP, '--server', $values.SQL_SERVER_NAME,
        '--name', $firewallName, '--start-ip-address', $runnerIp, '--end-ip-address', $runnerIp,
        '--output', 'none')
    $env:ConnectionStrings__Dogfight = "Server=tcp:$($values.SQL_SERVER_FQDN),1433;Database=$($values.SQL_DATABASE_NAME);Authentication=Active Directory Default;Encrypt=True;TrustServerCertificate=False;Connect Timeout=120;"
    Invoke-Checked (Join-Path $PWD 'artifacts/efbundle') @('--connection', $env:ConnectionStrings__Dogfight)
}
finally {
    Remove-Item Env:\ConnectionStrings__Dogfight -ErrorAction SilentlyContinue
    Remove-RunnerFirewall $values
}
