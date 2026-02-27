#!/bin/sh
# Embedding service startup: starts Ollama, pulls nomic-embed-text,
# and registers it under the alias "Qwen/Qwen3-Embedding-0.6B".

set -e

echo ">>> Starting Ollama Embedding service (port 9290)..."
ollama serve &
SERVER_PID=$!

# Wait for Ollama to be ready
echo ">>> Waiting for Ollama to become ready..."
until ollama list > /dev/null 2>&1; do
  sleep 2
done
echo ">>> Ollama is ready."

# Pull model only if not already present
if ollama list 2>/dev/null | grep -q "nomic-embed-text"; then
  echo ">>> nomic-embed-text already installed, skipping."
else
  echo ">>> Pulling nomic-embed-text (~274MB)..."
  ollama pull nomic-embed-text
  echo ">>> nomic-embed-text downloaded."
fi

# Create alias: chatbot sends requests with model name "Qwen/Qwen3-Embedding-0.6B"
if ollama list 2>/dev/null | grep -q "Qwen/Qwen3-Embedding-0.6B"; then
  echo ">>> Alias Qwen/Qwen3-Embedding-0.6B already exists."
else
  echo ">>> Creating alias: Qwen/Qwen3-Embedding-0.6B -> nomic-embed-text"
  ollama create Qwen/Qwen3-Embedding-0.6B -f /models/Modelfile.embed
  echo ">>> Alias created."
fi

echo ">>> Embedding service ready at http://westaco-chatbot-vllm-embed:9290"
wait $SERVER_PID
