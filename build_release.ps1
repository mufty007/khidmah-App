# Builds the Google Play upload bundle:
#   build\app\outputs\bundle\release\app-release.aab
#
# Needs lib\core\config\env.json (Supabase config) and android\key.properties
# (upload key). Bump `version:` in pubspec.yaml before every new upload: the
# number after + must go up each time.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

foreach ($f in 'lib\core\config\env.json', 'android\key.properties') {
    if (-not (Test-Path $f)) { throw "Missing $f - see PLAY_STORE.md" }
}

flutter build appbundle --release --dart-define-from-file=lib/core/config/env.json
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host ""
Write-Host "Upload this file in Play Console:" -ForegroundColor Green
Write-Host "  $PSScriptRoot\build\app\outputs\bundle\release\app-release.aab"
