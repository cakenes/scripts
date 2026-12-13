#!/bin/sh
# Lock the vault and disarm auto-unlock.
ok=1
for u in $(vault-folders --units); do systemctl stop --no-ask-password "$u" || ok=; done
if [ -z "$ok" ]; then
  busy=$(vault-folders | xargs -r -I{} lsof +f -- {} 2>/dev/null | awk '$1 != "COMMAND" {print $1" ("$2")"}' | sort -u | tr '\n' ' ')
  notify-send -u critical -i dialog-error "Vault" "Lock failed${busy:+, in use by: $busy}"
  exit 1
fi
for u in $(vault-folders --automounts); do systemctl stop --no-ask-password "$u"; done
notify-send -i changes-prevent "Vault" "Locked"
