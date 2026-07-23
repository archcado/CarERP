$ErrorActionPreference = "Stop"

Set-Location -LiteralPath $PSScriptRoot
. "$PSScriptRoot\.env.ps1"

$env:CARERP_GMAIL_APP_PASSWORD =
    $env:CARERP_GMAIL_APP_PASSWORD -replace "\s", ""

if ([string]::IsNullOrWhiteSpace($env:CARERP_GMAIL_APP_PASSWORD) -or
    $env:CARERP_GMAIL_APP_PASSWORD -eq "REPLACE_WITH_GMAIL_APP_PASSWORD") {
    throw "Set CARERP_GMAIL_APP_PASSWORD in .env.ps1 before starting."
}

& "$PSScriptRoot\mvnw.cmd" spring-boot:run
exit $LASTEXITCODE
