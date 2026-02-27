#!/bin/sh
# LLM service startup: starts Ollama and pulls qwen2.5:3b.

set -e

echo ">>> Starting Ollama LLM service (port 9292)..."
ollama serve &
SERVER_PID=$!

# Wait for Ollama to be ready
echo ">>> Waiting for Ollama to become ready..."
until ollama list > /dev/null 2>&1; do
  sleep 2
done
echo ">>> Ollama is ready."

# Pull model only if not already present
if ollama list 2>/dev/null | grep -q "qwen2.5:3b"; then
  echo ">>> qwen2.5:3b already installed, skipping."
else
  echo ">>> Pulling qwen2.5:3b (~1.9GB, this may take a while)..."
  ollama pull qwen2.5:3b
  echo ">>> qwen2.5:3b downloaded."
fi

# Pre-warm the model so first request isn't slow
echo ">>> Pre-warming qwen2.5:3b into memory..."
echo "warmup" | ollama run qwen2.5:3b > /dev/null 2>&1 && echo ">>> qwen2.5:3b is warm." || echo ">>> Warm-up failed (non-fatal)."

echo ">>> LLM service ready at http://westaco-chatbot-vllm:9292"
wait $SERVER_PID
