#!/usr/bin/env bash
set -euo pipefail

MODEL="unsloth/Qwen4-35B-A3B-GGUF"
BASE="http://127.0.0.1:8888"
KEY_FILE="$HOME/.config/llama-server/api-key"
DEADLINE=300

# Both engines bind 127.0.0.1:8888, so free the port first.
if systemctl --user is-active --quiet gufo.service; then
  echo "stopping gufo to free port 8888"
  systemctl --user stop gufo.service
fi

# The image model holds RAM the LLM needs.
if systemctl --user is-active --quiet gufo-image.service; then
  echo "stopping gufo-image to free memory"
  systemctl --user stop gufo-image.service
fi

echo "starting llama-server"
systemctl --user start llama-server.service

# The model is load-on-startup=false; this request blocks until it is loaded
# and serving, which is the real "ready" signal.
key="$(cat "$KEY_FILE")"
code=""
while [ "$SECONDS" -lt "$DEADLINE" ]; do
  code="$(curl -s --max-time 240 -o /dev/null -w '%{http_code}' \
    -X POST "$BASE/v1/chat/completions" \
    -H "Authorization: Bearer $key" \
    -H 'Content-Type: application/json' \
    -d "{\"model\":\"$MODEL\",\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}],\"max_tokens\":1}" \
    || true)"
  if [ "$code" = "200" ]; then
    echo "llama ready: $MODEL loaded"
    exit 0
  fi
  sleep 3
done

echo "llama not ready after ${DEADLINE}s (last HTTP ${code:-none})" >&2
exit 1