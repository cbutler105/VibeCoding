$ErrorActionPreference = 'Stop'
$envPath = Join-Path (Split-Path $PSScriptRoot -Parent) '.env'
if (-not (Test-Path -LiteralPath $envPath)) {
    $random = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))
    Set-Content -LiteralPath $envPath -Value "MSSQL_SA_PASSWORD=Df!a$random" -Encoding utf8NoBOM
    Write-Output 'Created ignored local SQL credentials in .env.'
}
