param([string]$Version = '0.40.6')
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$architecture = if ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture -eq 'Arm64') { 'arm64' } else { 'amd64' }
New-Item -ItemType Directory -Force pocketbase | Out-Null
$archive = Join-Path (Get-Location) 'pocketbase/pocketbase.zip'
Invoke-WebRequest "https://github.com/pocketbase/pocketbase/releases/download/v$Version/pocketbase_${Version}_windows_$architecture.zip" -OutFile $archive
Expand-Archive -LiteralPath $archive -DestinationPath pocketbase -Force
& ./pocketbase/pocketbase.exe --version
if ($LASTEXITCODE -ne 0) { throw 'PocketBase installation failed' }
