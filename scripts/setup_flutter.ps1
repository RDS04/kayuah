<#
.SYNOPSIS
    Melengkapi struktur platform Flutter (Android/iOS/Gradle) untuk proyek Kayuh
    tanpa menimpa lib/, pubspec.yaml, atau AndroidManifest.xml yang sudah berisi izin.
#>

$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Error "Flutter SDK tidak ditemukan di PATH. Pasang dari https://docs.flutter.dev/get-started/install lalu coba lagi."
    exit 1
}

$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot

try {
    $manifestPath = Join-Path $projectRoot "android\app\src\main\AndroidManifest.xml"
    $manifestBackup = $null

    if (Test-Path $manifestPath) {
        $manifestBackup = Get-Content -Raw -Path $manifestPath
    }

    if (-not (Test-Path (Join-Path $projectRoot "android\gradlew.bat"))) {
        Write-Host "==> Menjalankan 'flutter create' untuk melengkapi file platform & Gradle..." -ForegroundColor Cyan
        flutter create --org com.kayuh --project-name kayuh .
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }

    if ($null -ne $manifestBackup) {
        Write-Host "==> Memastikan AndroidManifest.xml tetap memakai izin lengkap Kayuh..." -ForegroundColor Cyan
        $manifestDir = Split-Path -Parent $manifestPath
        if (-not (Test-Path $manifestDir)) {
            New-Item -ItemType Directory -Force -Path $manifestDir | Out-Null
        }
        Set-Content -Path $manifestPath -Value $manifestBackup -Encoding UTF8
    }

    Write-Host "==> Mengunduh dependensi (flutter pub get)..." -ForegroundColor Cyan
    flutter pub get
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "==> Memeriksa analisis statis (flutter analyze)..." -ForegroundColor Cyan
    flutter analyze
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "`nSelesai! Proyek Kayuh siap dijalankan dengan 'flutter run'." -ForegroundColor Green
}
finally {
    Pop-Location
}
