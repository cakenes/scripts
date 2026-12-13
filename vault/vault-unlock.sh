#!/bin/sh
# Unlock the gocryptfs vault by touching an automounted folder (pops the password box).
if findmnt -n /mnt/vault >/dev/null; then
  notify-send -i changes-allow "Vault" "Already unlocked"
  exit 0
fi
if ls -A "$HOME/documents" >/dev/null 2>&1 && findmnt -n /mnt/vault >/dev/null; then
  notify-send -i changes-allow "Vault" "Unlocked"
else
  notify-send -u critical -i dialog-error "Vault" "Unlock failed or cancelled"
  exit 1
fi
