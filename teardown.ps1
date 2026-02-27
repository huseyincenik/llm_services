# teardown.ps1 - Stop and remove LLM service containers
# Usage: .\teardown.ps1 [-RemoveModels]
#   -RemoveModels  Also delete downloaded model data (volumes). Requires re-download on next start.
# Run from: C:\Users\huseyin.cenik\Desktop\projects\llm-services

param(
    [switch]$RemoveModels
)

$ErrorActionPreference = "SilentlyContinue"
Set-Location $PSScriptRoot

Write-Host ""
Write-Host "=== LLM Services - Teardown ===" -ForegroundColor Cyan

if ($RemoveModels) {
    Write-Host "[INFO] -RemoveModels flag set: volumes (downloaded models) will also be deleted." -ForegroundColor Yellow
    Write-Host "       Models will need to be re-downloaded on next start." -ForegroundColor Yellow
    Write-Host ""
}

# Stop and remove containers
Write-Host "Stopping and removing containers..." -ForegroundColor Cyan
if ($RemoveModels) {
    docker compose down -v 2>&1
} else {
    docker compose down 2>&1
}

if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Containers removed." -ForegroundColor Green
} else {
    Write-Host "[WARN] docker compose down returned an error (containers may not have existed)." -ForegroundColor Yellow
}

# Final status
Write-Host ""
Write-Host "Remaining llm-service containers:" -ForegroundColor DarkGray
$remaining = docker ps -a --format "table {{.Names}}`t{{.Status}}" 2>$null |
             Select-String "westaco-chatbot-vllm"
if ($remaining) {
    $remaining | ForEach-Object { Write-Host "  $_" -ForegroundColor Yellow }
} else {
    Write-Host "  (none)" -ForegroundColor Green
}

Write-Host ""
if ($RemoveModels) {
    Write-Host "Teardown complete. Containers and model volumes removed." -ForegroundColor Green
} else {
    Write-Host "Teardown complete. Containers removed; model data retained in volumes." -ForegroundColor Green
    Write-Host "Run '.\start.ps1' to start again (no re-download needed)." -ForegroundColor DarkGray
}
Write-Host ""
