# Serve o app web já compilado. Sempre usa a porta livre 8787.
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$dart = "C:\flutter\bin\cache\dart-sdk\bin\dart.exe"
$snap = "C:\flutter\bin\cache\flutter_tools.snapshot"

if (-not (Test-Path "build\web\index.html")) {
    Write-Host "Compilando (primeira vez)..." -ForegroundColor Yellow
    & $dart $snap build web --release --no-pub
}

$port = 8787
Write-Host "Claudio em http://127.0.0.1:$port" -ForegroundColor Green
Start-Process "http://127.0.0.1:$port"
python -m http.server $port --directory "build\web"
