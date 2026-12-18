#!/usr/bin/env bash
set -euo pipefail

DESKTOP="${GUFO_DESKTOP:-used@192.168.2.10}"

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

ssh -o BatchMode=yes -o ConnectTimeout=10 "$DESKTOP" \
  'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user stop gufo.service'