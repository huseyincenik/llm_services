# llm-services

LLM and Embedding services that run **independently** from the main `westaco-chatbot` project.

> ⚠️ **This folder must be deployed separately before starting the chatbot.**
> If you only ran `./deploy.sh` from the main project, the chatbot containers
> are up but they cannot process any queries until these LLM services are also running.

---

## How it fits into the full deployment

A fresh server deployment requires **two steps**, in order:

```
Step 1:  cd llm_services && docker compose up -d      ← THIS folder
Step 2:  cd westaco-chatbot && ./deploy.sh            ← Main project
```

The chatbot (`chatbot_ui`, `celery_worker`) will start successfully either way,
but **all AI queries will fail** with a connection error until Step 1 is done.

---

## Architecture

```
chatbot_ui container
    │
    ├─► http://westaco-chatbot-vllm:9292/v1/chat/completions
    │       └── [westaco-chatbot-vllm container]
    │               Ollama → model alias: AlphaGaO/Qwen3-14B-GPTQ
    │                         backed by: qwen3:14b (~9GB)
    │
    └─► http://westaco-chatbot-vllm-embed:9290/v1/embeddings
            └── [westaco-chatbot-vllm-embed container]
                    Ollama → model alias: Qwen/Qwen3-Embedding-0.6B
                              backed by: nomic-embed-text (~274MB)

All containers share: westaco-chatbot-network (Docker bridge network)
```

These model names (`AlphaGaO/Qwen3-14B-GPTQ`, `Qwen/Qwen3-Embedding-0.6B`) are
defined in the main project repository (`weschatbot.cfg`) and must match exactly —
do not change them.

---

## Requirements

- Docker + Docker Compose
- The `westaco-chatbot-network` Docker network must exist
  *(created automatically when the main project runs `docker compose up`)*
- **Disk space:** ~10GB free (qwen3:14b ~9GB + nomic-embed-text ~274MB)
- GPU is optional — works on CPU too, but responses will be significantly slower
  (~2–3 min/response on CPU with the 14B model)

---

## Quick Start (Linux)

```bash
# 1. Make sure the shared Docker network exists
sudo docker network ls | grep westaco-chatbot-network

# If missing, create it manually:
# sudo docker network create westaco-chatbot-network

# 2. Go to the llm_services directory
cd /opt/llm_services    # adjust path if different

# 3. Start the services (first run will download models — takes several minutes)
sudo docker compose up -d

# 4. Watch the LLM download and startup progress
sudo docker logs -f westaco-chatbot-vllm

# 5. Watch the embedding service startup
sudo docker logs -f westaco-chatbot-vllm-embed

# 6. Verify both models are loaded
sudo docker exec westaco-chatbot-vllm ollama list
sudo docker exec westaco-chatbot-vllm-embed ollama list
```

Expected output of step 6:
```
NAME                          ID              SIZE      MODIFIED
AlphaGaO/Qwen3-14B-GPTQ      ...             ...       ...
qwen3:14b                     ...             ...       ...
```
```
NAME                              ID              SIZE      MODIFIED
Qwen/Qwen3-Embedding-0.6B         ...             ...       ...
nomic-embed-text                  ...             ...       ...
```

---

## Verify services are working

```bash
# Test LLM (port 9292)
curl -s http://localhost:9292/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{"model":"AlphaGaO/Qwen3-14B-GPTQ","messages":[{"role":"user","content":"hello"}],"stream":false}' \
  | python3 -m json.tool | grep content

# Test Embedding (port 9290)
curl -s http://localhost:9290/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{"model":"Qwen/Qwen3-Embedding-0.6B","input":"test"}' \
  | python3 -m json.tool | grep -c "embedding"
```

---

## Stop

```bash
sudo docker compose down
```

This stops the containers but keeps the downloaded models on disk (Docker volumes).
To also delete the models and free disk space: `sudo docker compose down -v`

---

## Notes

- Model aliases (`AlphaGaO/Qwen3-14B-GPTQ`, `Qwen/Qwen3-Embedding-0.6B`) are
  registered via `models/Modelfile.llm` and `models/Modelfile.embed`. The chatbot
  uses these exact names — do not rename them.
- No changes are needed in the main `westaco-chatbot` project or its `.env` file.
- On a GPU machine, make sure the NVIDIA Container Runtime is set as the default
  Docker runtime before starting:
  ```bash
  sudo nvidia-ctk runtime configure --runtime=docker --set-as-default
  sudo systemctl restart docker
  ```
  The containers will then use the GPU automatically.
- To use a smaller/faster model on low-resource machines, change `FROM qwen3:14b`
  to `FROM qwen3:1.7b` in `models/Modelfile.llm` before starting.
