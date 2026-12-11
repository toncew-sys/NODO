# Compatibilidad: NODO ahora se ejecuta en modo portable, sin instalacion tradicional.
$ErrorActionPreference = 'Stop'
$url = 'https://raw.githubusercontent.com/toncew-sys/NODO/main/abrir.ps1'
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing
    Invoke-Expression $response.Content
}
catch {
    Write-Host ("No se pudo iniciar NODO: " + $_.Exception.Message) -ForegroundColor Red
}
