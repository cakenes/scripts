#!/bin/sh
# Vault folders from /etc/fstab. Options: --units, --automounts
folders=$(awk '$1 !~ /^#/ && $1 ~ "^/mnt/vault/" && $4 ~ /bind/ { print $2 }' /etc/fstab)

case "$1" in
  --units)
    for f in $folders; do systemd-escape -p --suffix=mount "$f"; done
    echo mnt-vault.mount
    echo vault-open.service ;;
  --automounts)
    for f in $folders; do systemd-escape -p --suffix=automount "$f"; done ;;
  *)
    printf '%s\n' $folders ;;
esac
