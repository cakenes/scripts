#!/usr/bin/env bash
set -euo pipefail
systemctl --user stop gufo.service gufo-image.service llama-server.service
echo "model engines stopped"