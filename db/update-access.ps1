$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath "$PSScriptRoot\..\secrets\demo-input.json" -PathType Leaf)) {
    throw 'Missing secrets/demo-input.json. See README.md.'
}
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$secure = Read-Host 'MySQL root (127.0.0.1:3306)' -AsSecureString
try {
    [System.Net.NetworkCredential]::new('', $secure).Password | node "$PSScriptRoot\update-access.js"
    if ($LASTEXITCODE -ne 0) { throw 'Access update failed' }
} finally {
    $secure.Dispose()
}
