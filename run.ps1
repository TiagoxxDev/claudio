# Sobe o modo local ilimitado: garante o Ollama, serve o build e abre o navegador.
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$ollamaHome = "$env:LOCALAPPDATA\Programs\Ollama"
$ollamaExe = "$ollamaHome\ollama.exe"

function Ollama-Up {
    try {
        return (Invoke-WebRequest "http://127.0.0.1:11434/api/tags" -UseBasicParsing -TimeoutSec 2).StatusCode -eq 200
    } catch {
        return $false
    }
}

if (Test-Path $ollamaExe) {
    if (-not (Ollama-Up)) {
        Write-Host "Iniciando Ollama..." -ForegroundColor Yellow
        Start-Process "$ollamaHome\ollama app.exe"
        for ($i = 0; $i -lt 40 -and -not (Ollama-Up); $i++) {
            Start-Sleep -Milliseconds 500
        }
    }
    if (Ollama-Up) {
        $tags = (Invoke-WebRequest "http://127.0.0.1:11434/api/tags" -UseBasicParsing -TimeoutSec 5).Content | ConvertFrom-Json
        $local = @($tags.models | Where-Object { $_.name -like "claudio*" })
        if ($local.Count -gt 0) {
            Write-Host "Modelo local: $($local[0].name) (ilimitado)" -ForegroundColor Green
        } else {
            Write-Host "Aviso: modelo 'claudio' nao encontrado. Rode: ollama create claudio -f Modelfile" -ForegroundColor Yellow
        }
    }
} else {
    Write-Host "Ollama nao instalado. O app vai usar o GPT-6 Luna (100 msgs/dia)." -ForegroundColor Yellow
}

if (-not (Test-Path "build\web\index.html")) {
    Write-Host "Compilando (primeira vez)..." -ForegroundColor Yellow
    $dart = "C:\flutter\bin\cache\dart-sdk\bin\dart.exe"
    $snap = "C:\flutter\bin\cache\flutter_tools.snapshot"
    & $dart $snap build web --release --no-pub
}

function Port-Busy($p) {
    $client = New-Object Net.Sockets.TcpClient
    try {
        $client.Connect("127.0.0.1", $p)
        return $true
    } catch {
        return $false
    } finally {
        $client.Dispose()
    }
}

$port = 8787
while ((Port-Busy $port) -and $port -lt 8800) { $port++ }

Write-Host "Claudio em http://127.0.0.1:$port" -ForegroundColor Green
Start-Process "http://127.0.0.1:$port"
python -m http.server $port --directory "build\web"
