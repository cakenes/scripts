#!/usr/bin/env bash
set -euo pipefail

BASE="http://127.0.0.1:8899"
DEADLINE=600
DIR="$HOME/models/Swift-Qwen4-35B-A3B-GGUF/Q4_K_XL"
MODEL="$DIR/Swift-Qwen4-35B-A3B-Q4_K_XL-00001-of-00002.gguf"

if [ ! -f "$DIR/Swift-Qwen4-35B-A3B-Q4_K_XL-00002-of-00002.gguf" ]; then
  mkdir -p "$DIR"
  for part in 00001 00002; do
    curl -L -C - -o "$DIR/Swift-Qwen4-35B-A3B-Q4_K_XL-$part-of-00002.gguf" \
      "https://huggingface.co/ukisai/Swift-Qwen4-35B-A3B-GGUF/resolve/main/Q4_K_XL/Swift-Qwen4-35B-A3B-Q4_K_XL-$part-of-00002.gguf"
  done
fi

# The live LLM holds RAM the model needs; free it first.
systemctl --user stop gufo.service 2>/dev/null || true
systemctl --user stop llama-server.service 2>/dev/null || true
systemctl --user stop gufo-image.service 2>/dev/null || true

gufo serve --host 127.0.0.1 --port 8899 llm \
  --model "$MODEL" \
  --speculative mtp \
  --served-model-name Swift-Qwen4-35B-A3B \
  --context 131072 \
  --cache-disk "$HOME/.cache/gufo" &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT

code=""
while [ "$SECONDS" -lt "$DEADLINE" ]; do
  code="$(curl -s -o /dev/null -w '%{http_code}' "$BASE/health" || true)"
  if [ "$code" = "200" ]; then
    wait "$pid"
    exit 0
  fi
  sleep 3
done

echo "swift not ready after ${DEADLINE}s (last HTTP ${code:-none})" >&2
exit 1