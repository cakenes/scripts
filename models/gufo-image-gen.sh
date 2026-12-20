#!/usr/bin/env bash
set -euo pipefail

# usage: gufo-image-gen.sh <prompt> [outfile] [size]

PROMPT="${1:?usage: gufo-image-gen.sh <prompt> [outfile] [size]}"
OUT="${2:-$PWD/image-$(date +%Y%m%d-%H%M%S).png}"
SIZE="${3:-}"
IMG_BASE="http://127.0.0.1:8889"
LLM_BASE="http://127.0.0.1:8888"
MODEL="qwen-image-2.1-turbo"
DEADLINE=300

llm_was_up=false
systemctl --user is-active --quiet gufo.service && llm_was_up=true

wait_health() {
  local base="$1" deadline=$((SECONDS + DEADLINE)) code=""
  while [ "$SECONDS" -lt "$deadline" ]; do
    code="$(curl -s -o /dev/null -w '%{http_code}' "$base/health" || true)"
    if [ "$code" = "200" ]; then return 0; fi
    sleep 3
  done
  echo "$base not ready after ${DEADLINE}s (last HTTP ${code:-none})" >&2
  return 1
}

# The LLM is what runs this session: always bring it back, even on failure.
cleanup() {
  systemctl --user stop gufo-image.service || true
  if [ "$llm_was_up" = true ]; then
    echo "restarting gufo LLM"
    systemctl --user start gufo.service || true
    wait_health "$LLM_BASE" || echo "WARNING: gufo LLM not healthy after restart" >&2
  fi
}
trap cleanup EXIT TERM INT

# The image model needs RAM the LLM engines hold.
for svc in gufo.service llama-server.service; do
  if systemctl --user is-active --quiet "$svc"; then
    echo "stopping $svc to free memory"
    systemctl --user stop "$svc"
  fi
done

echo "starting gufo image server"
systemctl --user start gufo-image.service
wait_health "$IMG_BASE"

echo "generating image"
resp="$(curl -s --max-time 600 -X POST "$IMG_BASE/v1/images/generations" \
  -H 'Content-Type: application/json' \
  -d "$(jq -n --arg m "$MODEL" --arg p "$PROMPT" --arg s "$SIZE" \
    '{model: $m, prompt: $p, n: 1, response_format: "b64_json"} + (if $s != "" then {size: $s} else {} end)')")"

b64="$(jq -r '.data[0].b64_json // empty' <<<"$resp")"
if [ -n "$b64" ]; then
  printf '%s' "$b64" | base64 -d > "$OUT"
else
  url="$(jq -r '.data[0].url // empty' <<<"$resp")"
  if [ -n "$url" ]; then
    curl -sf --max-time 60 -o "$OUT" "$url"
  else
    echo "unexpected response: $resp" >&2
    exit 1
  fi
fi

echo "saved: $OUT"