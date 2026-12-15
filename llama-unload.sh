#!/bin/bash
set -euo pipefail

curl -fsS -X POST http://127.0.0.1:8888/models/unload \
  -H "Authorization: Bearer $(cat /home/used/.config/llama-server/api-key)" \
  -H "Content-Type: application/json" \
  -d '{"model": "unsloth/Qwen4-35B-A3B-GGUF"}'