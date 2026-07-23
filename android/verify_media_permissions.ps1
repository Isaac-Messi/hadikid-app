# Verify APK does not declare restricted photo/video permissions.
$ErrorActionPreference = "Stop"
$apk = Join-Path $PSScriptRoot "..\build\app\outputs\flutter-apk\app-release.apk"
if (-not (Test-Path $apk)) {
  $apk = Join-Path $PSScriptRoot "..\build\app\outputs\flutter-apk\app-debug.apk"
}
if (-not (Test-Path $apk)) {
  Write-Error "No APK found. Build first: flutter build apk"
}

$aapt = Get-ChildItem "$env:LOCALAPPDATA\Android\Sdk\build-tools" -Recurse -Filter aapt.exe |
  Sort-Object FullName -Descending |
  Select-Object -First 1 -ExpandProperty FullName

Write-Host "APK: $apk"
Write-Host "AAPT: $aapt"

$out = & $aapt dump permissions $apk 2>&1 | Out-String
Write-Host $out

$bad = @(
  "READ_MEDIA_IMAGES",
  "READ_MEDIA_VIDEO",
  "READ_MEDIA_VISUAL_USER_SELECTED",
  "READ_EXTERNAL_STORAGE"
) | Where-Object { $out -match $_ }

if ($bad.Count -gt 0) {
  Write-Host "FAIL: Restricted permissions still present:"
  $bad | ForEach-Object { Write-Host " - $_" }
  exit 1
}

Write-Host "OK: No restricted READ_MEDIA / READ_EXTERNAL_STORAGE permissions in APK."
