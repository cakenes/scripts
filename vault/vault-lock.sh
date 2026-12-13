#!/bin/sh
# Lock the gocryptfs vault: unmount every vault folder (from fstab), then the vault itself.
# No password needed thanks to /etc/polkit-1/rules.d/50-vault.rules.
open_folders=$(for f in $(vault-folders); do findmnt -n -t fuse.gocryptfs "$f"; done)
if ! findmnt -n /mnt/vault >/dev/null && [ -z "$open_folders" ]; then
  notify-send -i changes-prevent "Vault" "Already locked"
  exit 0
fi
# One unit per call: polkit only sees the unit name when units are stopped individually.
ok=1
for u in $(vault-folders --units); do systemctl stop --no-ask-password "$u" || ok=; done
if [ -n "$ok" ]; then
  notify-send -i changes-prevent "Vault" "Locked"
else
  busy=$(vault-folders | xargs -r -I{} lsof +f -- {} 2>/dev/null | awk '$1 != "COMMAND" {print $1" ("$2")"}' | sort -u | tr '\n' ' ')
  notify-send -u critical -i dialog-error "Vault" "Lock failed${busy:+, in use by: $busy}"
  exit 1
fi
