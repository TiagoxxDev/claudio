# Modo desenvolvimento com hot reload no Chrome.
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$dart = "C:\flutter\bin\cache\dart-sdk\bin\dart.exe"
$snap = "C:\flutter\bin\cache\flutter_tools.snapshot"

& $dart $snap run -d chrome --no-pub
