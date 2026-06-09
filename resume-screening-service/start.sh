#!/bin/bash

set -e

echo "Starting Ollama..."

ollama serve &
OLLAMA_PID=$!

# ждём пока поднимется API
sleep 5

echo "Pulling model (first run only)..."
ollama pull llama3

echo "Starting FastAPI..."

uvicorn app.main:app --host 0.0.0.0 --port 8000