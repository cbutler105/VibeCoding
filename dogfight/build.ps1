param(
    [Parameter(Position = 0)]
    [ValidateSet('setup', 'build', 'test', 'lint', 'e2e', 'run', 'db-check')]
    [string] $Task = 'test'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Set-Location $PSScriptRoot

function Invoke-Checked {
    param([string] $Command, [string[]] $Arguments)

    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Command failed with exit code $LASTEXITCODE."
    }
}

if ($Task -eq 'db-check') {
    Invoke-Checked 'docker' @(
        'compose', '-f', '.devcontainer/docker-compose.yml', 'exec', '-T', 'sql',
        '/bin/bash', '-c',
        '/opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -Q "SET NOCOUNT ON; SELECT 1 AS Ready"'
    )
    exit
}

$nodeVersion = & node --version
if ($LASTEXITCODE -ne 0 -or $nodeVersion -notmatch '^v(22\.\d+\.\d+)$' -or
    [version] $Matches[1] -lt [version] '22.22.2') {
    throw 'Node 22.22.2 or newer within major 22 is required. Reopen in the development container.'
}
$sdkVersion = & dotnet --version
if ($LASTEXITCODE -ne 0 -or $sdkVersion -notmatch '^10\.') {
    throw '.NET 10 SDK is required. Reopen in the development container.'
}

switch ($Task) {
    'setup' {
        & (Join-Path $PSScriptRoot '.devcontainer/initialize.ps1')
        Invoke-Checked 'dotnet' @('restore', 'Dogfight.sln', '--locked-mode')
        Invoke-Checked 'npm' @('ci')
    }
    'build' {
        Invoke-Checked 'dotnet' @('build', 'Dogfight.sln', '--no-restore')
        Invoke-Checked 'npm' @('run', 'build', '--workspace', 'src/web')
    }
    'test' {
        Invoke-Checked 'node' @('--test', 'tests/deployment/deployment.test.mjs')
        Invoke-Checked 'dotnet' @('test', 'Dogfight.sln', '--no-restore', '--verbosity', 'minimal')
        Invoke-Checked 'npm' @('run', 'test', '--workspace', 'src/web')
    }
    'lint' {
        Invoke-Checked 'dotnet' @('format', 'Dogfight.sln', '--no-restore', '--verify-no-changes')
        Invoke-Checked 'npm' @('exec', '--', 'eslint', '--config', 'src/web/eslint.config.js',
            'src/web', 'tests/e2e', '--max-warnings', '0')
        Invoke-Checked 'npm' @('run', 'typecheck', '--workspace', 'src/web')
        Invoke-Checked 'npm' @('exec', '--', 'prettier', '--config', 'src/web/.prettierrc.json',
            '--ignore-path', 'src/web/.prettierignore', '--check', 'src/web', 'tests/e2e', 'package.json')
    }
    'e2e' {
        Invoke-Checked 'npm' @('run', 'e2e', '--workspace', 'src/web')
    }
    'run' {
        Invoke-Checked 'dotnet' @('build', 'src/Dogfight.Api', '--no-restore')
        $apiDll = (Invoke-Checked 'dotnet' @(
            'msbuild', 'src/Dogfight.Api/Dogfight.Api.csproj', '-nologo', '-getProperty:TargetPath'
        )).Trim()
        $api = Start-Process -FilePath (Get-Command dotnet).Source -ArgumentList @(
            "`"$apiDll`"", '--urls', 'http://0.0.0.0:5050'
        ) -WorkingDirectory (Join-Path $PSScriptRoot 'src/Dogfight.Api') -NoNewWindow -PassThru
        try {
            Invoke-Checked 'npm' @('run', 'dev', '--workspace', 'src/web')
        }
        finally {
            if (-not $api.HasExited) {
                Stop-Process -Id $api.Id
            }
        }
    }
}
