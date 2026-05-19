# Phone reaches the laptop backend over USB (no Wi-Fi / hotspot peer routing needed).
# 1. Connect the Android phone with USB debugging enabled.
# 2. Run this script whenever you plug in or restart adb.
# 3. In the app login screen set Backend URL to: http://127.0.0.1:8080

$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) {
    $adb = "$env:USERPROFILE\AppData\Local\Android\Sdk\platform-tools\adb.exe"
}
if (-not (Test-Path $adb)) {
    Write-Error "adb not found. Install Android SDK platform-tools or set ANDROID_HOME."
    exit 1
}

& $adb devices
& $adb reverse tcp:8080 tcp:8080
Write-Host ""
Write-Host "OK: phone http://127.0.0.1:8080 -> laptop :8080"
Write-Host "In WatchAuth login, use Backend URL: http://127.0.0.1:8080"
Write-Host "Verify backend on laptop: http://localhost:8080/actuator/health"
