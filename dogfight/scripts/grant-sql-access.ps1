param(
    [string] $DeploymentIdentityName = $env:SQL_DEPLOYMENT_IDENTITY_NAME,
    [string] $DeploymentPrincipalId = $env:SQL_DEPLOYMENT_PRINCIPAL_ID
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Set-Location (Split-Path $PSScriptRoot -Parent)
Import-Module SqlServer -RequiredVersion 22.4.5.1 -ErrorAction Stop

$json = azd env get-values --output json
if ($LASTEXITCODE -ne 0) { throw 'Cannot load provisioned SQL environment.' }
$values = $json | ConvertFrom-Json
foreach ($name in @('SQL_SERVER_FQDN', 'SQL_DATABASE_NAME', 'API_IDENTITY_NAME', 'API_IDENTITY_PRINCIPAL_ID')) {
    if (-not $values.$name) { throw "Missing $name." }
}
if (-not $DeploymentIdentityName -or -not $DeploymentPrincipalId) {
    throw 'Bootstrap the environment-scoped OIDC identity and set SQL_DEPLOYMENT_IDENTITY_NAME and SQL_DEPLOYMENT_PRINCIPAL_ID first.'
}
$sql = 'SET XACT_ABORT ON; BEGIN TRANSACTION;'
foreach ($identity in @(
    @{ Name = $values.API_IDENTITY_NAME; Id = $values.API_IDENTITY_PRINCIPAL_ID; Migrator = $false },
    @{ Name = $DeploymentIdentityName; Id = $DeploymentPrincipalId; Migrator = $true }
)) {
    if ($identity.Name -notmatch '^[a-zA-Z0-9][a-zA-Z0-9-]{1,62}[a-zA-Z0-9]$') {
        throw 'SQL identity name must be an unambiguous ASCII resource name.'
    }
    $id = [guid]::Parse($identity.Id)
    $sid = '0x' + (($id.ToByteArray() | ForEach-Object { $_.ToString('x2') }) -join '')
    $name = $identity.Name
    $sql += @"

IF DATABASE_PRINCIPAL_ID(N'$name') IS NULL
    CREATE USER [$name] WITH SID = $sid, TYPE = E;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'$name' AND sid = $sid)
    THROW 50000, 'Existing SQL principal has an unexpected identity SID.', 1;
GRANT CONNECT TO [$name];
"@
    if ($identity.Migrator) {
        foreach ($role in @('db_ddladmin', 'db_datareader', 'db_datawriter')) {
            $sql += @"

IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members
    WHERE role_principal_id = DATABASE_PRINCIPAL_ID(N'$role')
      AND member_principal_id = DATABASE_PRINCIPAL_ID(N'$name'))
    ALTER ROLE [$role] ADD MEMBER [$name];
"@
        }
    }
}
$sql += "`nCOMMIT;"
$token = az account get-access-token --resource https://database.windows.net/ --query accessToken --output tsv
if ($LASTEXITCODE -ne 0 -or -not $token) { throw 'Entra SQL administrator login is required.' }
try {
    Invoke-Sqlcmd -ServerInstance $values.SQL_SERVER_FQDN -Database $values.SQL_DATABASE_NAME `
        -AccessToken $token -Query $sql -AbortOnError -DisableVariables -DisableCommands `
        -ConnectionTimeout 120 -QueryTimeout 120 -ErrorAction Stop
}
finally {
    $token = $null
}
Write-Host 'SQL identities granted: runtime CONNECT only; separate deployment identity has migration permissions.'
