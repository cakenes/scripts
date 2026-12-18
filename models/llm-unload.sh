#!/usr/bin/env bash
set -euo pipefail
systemctl --user stop gufo.service llama-server.service
echo "llm engines stopped"