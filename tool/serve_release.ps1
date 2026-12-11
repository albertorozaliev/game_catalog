param([string]$Build = 'build/js-release', [int]$Port = 8090, [switch]$SeedDemo)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$binary = Join-Path (Get-Location) 'pocketbase/pocketbase.exe'
if (-not (Test-Path $binary)) { throw 'Run ./tool/install_pocketbase.ps1 first' }
node tool/prepare_public.cjs $Build
if ($LASTEXITCODE -ne 0) { throw 'Failed to prepare static files' }
$env:PB_SEED_DEMO = if ($SeedDemo) { 'true' } else { 'false' }
Write-Host "Application: http://127.0.0.1:$Port/game_catalog/"
Write-Host "PocketBase dashboard: http://127.0.0.1:$Port/_/"
& $binary serve "--http=127.0.0.1:$Port" --dir=./pocketbase/pb_data --migrationsDir=./pocketbase/pb_migrations --publicDir=./build/pb-public --automigrate=false
