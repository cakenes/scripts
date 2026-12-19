#!/usr/bin/env bash
set -euo pipefail

DESKTOP="${GUFO_DESKTOP:-used@192.168.2.10}"
PORT="${GUFO_SSH_PORT:-22}"
HOST="${DESKTOP#*@}"
URL="http://${HOST}:8888/health"
DEADLINE=280

ssh -p "$PORT" -o BatchMode=yes -o ConnectTimeout=10 "$DESKTOP" \
  'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user start gufo.service'

code=""
while [ "$SECONDS" -lt "$DEADLINE" ]; do
  code="$(curl -s -o /dev/null -w '%{http_code}' "$URL" || true)"
  if [ "$code" = "200" ]; then
    exit 0
  fi
  sleep 5
done

echo "gufo not ready after ${DEADLINE}s (last HTTP ${code:-none})" >&2
exit 1