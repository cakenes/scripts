#!/usr/bin/env bash
set -euo pipefail

BASE="http://127.0.0.1:8889"
DEADLINE=300

# The image model needs RAM the LLM engines hold, so free memory first.
for svc in gufo.service llama-server.service; do
  if systemctl --user is-active --quiet "$svc"; then
    echo "stopping $svc to free memory"
    systemctl --user stop "$svc"
  fi
done

echo "starting gufo image server"
systemctl --user start gufo-image.service

# gufo loads the model eagerly and answers 503 until ready, then 200.
code=""
while [ "$SECONDS" -lt "$DEADLINE" ]; do
  code="$(curl -s -o /dev/null -w '%{http_code}' "$BASE/health" || true)"
  if [ "$code" = "200" ]; then
    echo "gufo image ready"
    exit 0
  fi
  sleep 3
done

echo "gufo image not ready after ${DEADLINE}s (last HTTP ${code:-none})" >&2
exit 1