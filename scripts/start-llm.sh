#!/bin/sh
# LLM service startup: starts Ollama and pulls qwen3:14b.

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
if ollama list 2>/dev/null | grep -q "qwen3:14b"; then
  echo ">>> qwen3:14b already installed, skipping."
else
  echo ">>> Pulling qwen3:14b (~9GB, this may take a while)..."
  ollama pull qwen3:14b
  echo ">>> qwen3:14b downloaded."
fi

# Create alias: chatbot sends requests with model name "AlphaGaO/Qwen3-14B-GPTQ"
if ollama list 2>/dev/null | grep -q "AlphaGaO/Qwen3-14B-GPTQ"; then
  echo ">>> Alias AlphaGaO/Qwen3-14B-GPTQ already exists."
else
  echo ">>> Creating alias: AlphaGaO/Qwen3-14B-GPTQ -> qwen3:14b"
  ollama create AlphaGaO/Qwen3-14B-GPTQ -f /models/Modelfile.llm
  echo ">>> Alias created."
fi

# Pre-warm the model so first request isn't slow
echo ">>> Pre-warming qwen3:14b into memory..."
echo "warmup" | ollama run AlphaGaO/Qwen3-14B-GPTQ > /dev/null 2>&1 && echo ">>> qwen3:14b is warm." || echo ">>> Warm-up failed (non-fatal)."

echo ">>> LLM service ready at http://westaco-chatbot-vllm:9292"
wait $SERVER_PID
