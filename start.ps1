# start.ps1 - Start LLM services if not already running
# Usage: .\start.ps1
# Run from: C:\Users\huseyin.cenik\Desktop\projects\llm-services

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

Write-Host ""
Write-Host "=== LLM Services - Start ===" -ForegroundColor Cyan

# Check if the external network exists; create it if not
$networkExists = docker network ls --format "{{.Name}}" | Select-String -Quiet "^westaco-chatbot-network$"
if (-not $networkExists) {
    Write-Host "[WARN] Network 'westaco-chatbot-network' not found. Creating..." -ForegroundColor Yellow
    docker network create westaco-chatbot-network
    Write-Host "[OK]   Network created." -ForegroundColor Green
} else {
    Write-Host "[OK]   Network 'westaco-chatbot-network' exists." -ForegroundColor Green
}

# Check each container
$containers = @("westaco-chatbot-vllm", "westaco-chatbot-vllm-embed")
$needStart = $false

foreach ($c in $containers) {
    $status = docker inspect --format "{{.State.Status}}" $c 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[INFO] Container '$c' does not exist -> will be created." -ForegroundColor Yellow
        $needStart = $true
    } elseif ($status -ne "running") {
        Write-Host "[INFO] Container '$c' is '$status' -> will be restarted." -ForegroundColor Yellow
        $needStart = $true
    } else {
        Write-Host "[OK]   Container '$c' is already running." -ForegroundColor Green
    }
}

if (-not $needStart) {
    Write-Host ""
    Write-Host "All services are already running. Nothing to do." -ForegroundColor Green
    Write-Host ""
    Write-Host "  LLM endpoint:       http://localhost:9292/v1/chat/completions"
    Write-Host "  Embedding endpoint: http://localhost:9290/v1/embeddings"
    exit 0
}

Write-Host ""
Write-Host "Starting services (first run will download models - this may take several minutes)..." -ForegroundColor Cyan
docker compose up -d

if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] docker compose up failed." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Containers started. Waiting for models to be ready..." -ForegroundColor Cyan
Write-Host "(Follow progress: docker logs -f westaco-chatbot-vllm-embed)" -ForegroundColor DarkGray
Write-Host "(Follow progress: docker logs -f westaco-chatbot-vllm)" -ForegroundColor DarkGray
Write-Host ""

# Poll until both containers pass healthcheck
$timeout = 600  # 10 min max
$elapsed = 0
$interval = 10

while ($elapsed -lt $timeout) {
    $llmStatus   = docker inspect --format "{{.State.Health.Status}}" westaco-chatbot-vllm 2>$null
    $embedStatus = docker inspect --format "{{.State.Health.Status}}" westaco-chatbot-vllm-embed 2>$null

    $llmRunning   = ($llmStatus   -eq "healthy")
    $embedRunning = ($embedStatus -eq "healthy")

    Write-Host "  [$(Get-Date -Format 'HH:mm:ss')] LLM: $llmStatus | Embed: $embedStatus" -ForegroundColor DarkGray

    if ($llmRunning -and $embedRunning) {
        break
    }

    Start-Sleep -Seconds $interval
    $elapsed += $interval
}

if ($elapsed -ge $timeout) {
    Write-Host ""
    Write-Host "[WARN] Timed out waiting for healthy status." -ForegroundColor Yellow
    Write-Host "       Services may still be pulling models. Check logs:" -ForegroundColor Yellow
    Write-Host "         docker logs -f westaco-chatbot-vllm" -ForegroundColor Yellow
    Write-Host "         docker logs -f westaco-chatbot-vllm-embed" -ForegroundColor Yellow
} else {
    Write-Host ""
    Write-Host "=== All services are ready ===" -ForegroundColor Green
    Write-Host ""
    Write-Host "  LLM endpoint:       http://localhost:9292/v1/chat/completions"
    Write-Host "  Embedding endpoint: http://localhost:9290/v1/embeddings"
    Write-Host ""
    Write-Host "  Model (LLM):        AlphaGaO/Qwen3-14B-GPTQ  (backed by qwen2.5:3b)"
    Write-Host "  Model (Embedding):  Qwen/Qwen3-Embedding-0.6B (backed by nomic-embed-text)"
}
