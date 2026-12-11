param([string]$ApiBaseUrl = 'same-origin', [string]$BaseHref = '/game_catalog/')
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
function Invoke-Checked([scriptblock]$Command) {
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "Command failed with exit code $LASTEXITCODE" }
}
if (-not ($BaseHref.StartsWith('/') -and $BaseHref.EndsWith('/'))) {
    throw 'BaseHref must begin and end with /'
}
Invoke-Checked { flutter pub get }
Invoke-Checked { dart format --output=none --set-exit-if-changed lib test tool }
Invoke-Checked { flutter analyze }
Invoke-Checked { flutter test --coverage }
Invoke-Checked { node --test tool/pocketbase.test.cjs }
Invoke-Checked { flutter build web --release --no-web-resources-cdn --pwa-strategy=none "--base-href=$BaseHref" "--dart-define=API_BASE_URL=$ApiBaseUrl" --output=build/js-release }
Invoke-Checked { node tool/optimize_web.cjs build/js-release }
Invoke-Checked { flutter build web --release --wasm --no-web-resources-cdn --pwa-strategy=none "--base-href=$BaseHref" "--dart-define=API_BASE_URL=$ApiBaseUrl" --output=build/wasm }
Invoke-Checked { node tool/optimize_web.cjs build/wasm }
Write-Host 'Releases: build/js-release and build/wasm'
