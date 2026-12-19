#!/usr/bin/env bash
set -euo pipefail

# Skip if another Qwen session is still using the model: keep only
# qwen-code cli processes outside our own ancestor chain.
others="$(pgrep -f 'qwen-code/cli\.js' || true)"
pid="$PPID"
while [ -n "$pid" ] && [ "$pid" -gt 1 ]; do
  others="$(printf '%s\n' "$others" | grep -vx "$pid" || true)"
  pid="$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ' || true)"
done
if [ -n "$(printf '%s' "$others" | tr -d '[:space:]')" ]; then
  exit 0
fi

# Skip while the LXC daemon reports active sessions (best-effort; fails open).
env_file="$HOME/.local/share/qwen/qwen-serve.env"
if [ -r "$env_file" ]; then . "$env_file"; fi
url="${GUFO_REMOTE_STATUS_URL:-http://192.168.1.22:4170/daemon/status?detail=summary}"
active="$(curl -s -m 2 -H "Authorization: Bearer ${QWEN_SERVER_TOKEN:-}" "$url" 2>/dev/null | jq -r '.runtime.sessions.active // 0' 2>/dev/null || true)"
if [ -n "$active" ] && [ "$active" != "0" ]; then
  exit 0
fi

exec "$(dirname "$0")/llm-unload.sh"