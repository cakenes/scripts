#!/usr/bin/env bash
set -euo pipefail

BASE="http://127.0.0.1:8888"
DEADLINE=300

# Both engines bind 127.0.0.1:8888, so free the port first.
if systemctl --user is-active --quiet llama-server.service; then
  echo "stopping llama-server to free port 8888"
  systemctl --user stop llama-server.service
fi

# The image model holds RAM the LLM needs.
if systemctl --user is-active --quiet gufo-image.service; then
  echo "stopping gufo-image to free memory"
  systemctl --user stop gufo-image.service
fi

echo "starting gufo"
systemctl --user start gufo.service

# gufo loads the model eagerly and answers 503 until ready, then 200.
code=""
while [ "$SECONDS" -lt "$DEADLINE" ]; do
  code="$(curl -s -o /dev/null -w '%{http_code}' "$BASE/health" || true)"
  if [ "$code" = "200" ]; then
    echo "gufo ready"
    exit 0
  fi
  sleep 3
done

echo "gufo not ready after ${DEADLINE}s (last HTTP ${code:-none})" >&2
exit 1