#!/bin/sh
# Asks for the vault password in the user's Wayland session (called by gocryptfs as root).
# Runs as root, so take the user of the active graphical session.
SESSION=$(loginctl show-seat seat0 -p ActiveSession --value)
USER_NAME=$(loginctl show-session "$SESSION" -p Name --value)
USER_ID=$(id -u "$USER_NAME")
RUNTIME=/run/user/$USER_ID
WL=$(basename "$(ls "$RUNTIME"/wayland-[0-9]* 2>/dev/null | grep -v '\.lock$' | head -n1)")
exec runuser -u "$USER_NAME" -- env XDG_RUNTIME_DIR="$RUNTIME" WAYLAND_DISPLAY="$WL" \
  zenity --password --title="Unlock vault"
