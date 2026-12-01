# Builds a release APK and installs it over Wi-Fi (Android wireless debugging).
# Never prompts, so it can be run remotely. Pair the phone once beforehand:
#   adb pair <ip:port> <code>
#
#   tool\deploy.ps1                      find the phone, build, install, start
#   tool\deploy.ps1 -Device <ip:port>    connect to this address first
#   tool\deploy.ps1 -BuildOnly           only build the APK
param(
    [string]$Device,
    [switch]$BuildOnly
)

$ErrorActionPreference = 'Stop'
$package = 'com.example.fin_wise'
$root = Split-Path -Parent $PSScriptRoot
$apk = Join-Path $root 'build\app\outputs\flutter-apk\app-release.apk'

function Stop-Deploy([string]$message) {
    Write-Host "ERROR: $message"
    exit 1
}

# Connected phones; emulators are skipped.
function Get-Phones {
    @(adb devices | ForEach-Object {
        if ($_ -match '^(\S.*?)\s+device$' -and $matches[1] -notlike 'emulator-*') {
            $matches[1]
        }
    })
}

function Find-Phone {
    if ($Device) {
        adb connect $Device | Out-Host
        if ((Get-Phones) -notcontains $Device) {
            Stop-Deploy "$Device is not connected. Check Wireless debugging and the port."
        }
        return $Device
    }

    $phones = @(Get-Phones)
    if ($phones.Count -eq 0) {
        # The port changes, so look for the phone on the network.
        adb mdns services | ForEach-Object {
            if ($_ -match '_adb-tls-connect\._tcp\S*\s+(\S+:\d+)') {
                adb connect $matches[1] | Out-Host
            }
        }
        $phones = @(Get-Phones)
    }
    if ($phones.Count -eq 0) {
        Stop-Deploy ('No phone found. Turn on Wireless debugging on the same Wi-Fi, ' +
            'or pass -Device <ip:port>.')
    }

    # One phone can be listed twice (address and mDNS name).
    $serials = @($phones | ForEach-Object {
        "$(adb -s $_ shell getprop ro.serialno)".Trim()
    } | Select-Object -Unique)
    if ($serials.Count -gt 1) {
        Stop-Deploy "Several phones: $($phones -join ', '). Pass -Device."
    }
    return $phones[0]
}

Push-Location $root
try {
    # Found first, so an unreachable phone doesn't cost a build.
    if (-not $BuildOnly) {
        $phone = Find-Phone
        Write-Host "Phone: $phone"
    }

    # An APK of an earlier build must not pass for this one.
    if (Test-Path $apk) { Remove-Item $apk -Force }
    flutter build apk --release --target-platform android-arm64
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $apk)) { Stop-Deploy 'Build failed.' }
    Write-Host "APK: $apk"
    if ($BuildOnly) { exit 0 }

    # -r keeps the app's data. A different signing key makes this fail;
    # uninstalling would delete that data, so it is never done here.
    adb -s $phone install -r $apk
    if ($LASTEXITCODE -ne 0) { Stop-Deploy 'Install failed. The old version is untouched.' }
    adb -s $phone shell am start -n "$package/.MainActivity"
    Write-Host 'Done.'
}
finally {
    Pop-Location
}
