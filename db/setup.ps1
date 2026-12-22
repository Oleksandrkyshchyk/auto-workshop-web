[CmdletBinding()]
param([switch]$CheckOnly)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath "$PSScriptRoot\..\secrets\mysql-public.pem" -PathType Leaf)) {
    throw 'Missing trusted server key in secrets/mysql-public.pem. See README.md.'
}
$nodeArgs = @("$PSScriptRoot\setup.js")
if ($CheckOnly) { $nodeArgs += '--check' }
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$secure = Read-Host 'MySQL root (127.0.0.1:3306)' -AsSecureString
try {
    [System.Net.NetworkCredential]::new('', $secure).Password | node @nodeArgs
    if ($LASTEXITCODE -ne 0) { throw 'MySQL setup failed' }
} finally {
    $secure.Dispose()
}
