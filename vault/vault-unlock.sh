#!/bin/sh
# Re-arm auto-unlock and unlock the vault.
if findmnt -n /mnt/vault >/dev/null; then
  notify-send -i changes-allow "Vault" "Already unlocked"
  exit 0
fi
for u in $(vault-folders --automounts); do systemctl start --no-ask-password "$u"; done
folder=$(vault-folders | head -n1)
if [ -n "$folder" ] && ls -A "$folder" >/dev/null 2>&1 && findmnt -n /mnt/vault >/dev/null; then
  notify-send -i changes-allow "Vault" "Unlocked"
else
  notify-send -u critical -i dialog-error "Vault" "Unlock failed or cancelled"
  exit 1
fi
