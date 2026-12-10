param([string]$Build = 'build/js-release', [int]$Port = 7357)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$env:WEB_ROOT = (Resolve-Path $Build).Path
$env:WEB_BASE_PATH = '/game_catalog/'
$env:PORT = "$Port"
$env:NODE_ENV = 'production'
# Separate demonstration database: existing development data stays untouched.
$env:DATABASE_PATH = Join-Path (Get-Location) 'build/demo.sqlite'
Write-Host "Open http://localhost:$Port/game_catalog/"
node server/src/server.js
