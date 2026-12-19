#!/usr/bin/env sh
set -eu
. "$HOME/.local/share/qwen/qwen-serve.env"
exec chromium --new-window --app="http://127.0.0.1:4170/#token=${QWEN_SERVER_TOKEN}"