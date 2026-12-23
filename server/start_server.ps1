$ErrorActionPreference = "Stop"
Push-Location $PSScriptRoot
try {
    if (-not (Test-Path "node_modules")) {
        Write-Host "==> Mengunduh paket mysql2..." -ForegroundColor Cyan
        npm install
    }

    $ips = Get-NetIPAddress -AddressFamily IPv4 |
        Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" } |
        Select-Object -ExpandProperty IPAddress

    Write-Host "`nServer Auth MySQL (database: kayuah) berjalan." -ForegroundColor Green
    Write-Host "URL untuk Chrome/Web : http://localhost:3000"
    foreach ($ip in $ips) {
        Write-Host "URL untuk HP (Wi-Fi) : http://${ip}:3000"
    }
    Write-Host ""
    node index.js
}
finally {
    Pop-Location
}
