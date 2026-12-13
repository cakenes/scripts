#!/bin/sh
# Lock the gocryptfs vault: unmount the bind mounts, then the vault itself.
# No password needed thanks to /etc/polkit-1/rules.d/50-vault.rules (source: 50-vault.rules).
UNITS="$(systemd-escape -p --suffix=mount "$HOME/documents") mnt-vault.mount"
if ! findmnt -n /mnt/vault >/dev/null && ! findmnt -n -t fuse.gocryptfs "$HOME/documents" >/dev/null; then
  notify-send -i changes-prevent "Vault" "Already locked"
  exit 0
fi
# One unit per call: polkit only sees the unit name when units are stopped individually.
ok=1
for u in $UNITS; do systemctl stop --no-ask-password "$u" || ok=; done
if [ -n "$ok" ]; then
  notify-send -i changes-prevent "Vault" "Locked"
else
  busy=$(lsof +f -- "$HOME/documents" 2>/dev/null | awk 'NR>1 {print $1" ("$2")"}' | sort -u | tr '\n' ' ')
  notify-send -u critical -i dialog-error "Vault" "Lock failed${busy:+, folder in use by: $busy}"
  exit 1
fi
