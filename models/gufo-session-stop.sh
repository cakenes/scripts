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

exec "$(dirname "$0")/llm-unload.sh"