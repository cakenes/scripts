#!/bin/sh
# Vault mount points from /etc/fstab: the vault itself, then any folders bind-mounted out of it.
# Options: --units, --automounts, --mountpoint
vault=$(awk '$1 !~ /^#/ && $1 == "/dev/mapper/vault" { print $2 }' /etc/fstab)
binds=$(awk -v v="$vault/" '$1 !~ /^#/ && index($1, v) == 1 && $4 ~ /bind/ { print $2 }' /etc/fstab)

case "$1" in
  --units)
    for f in $binds $vault; do systemd-escape -p --suffix=mount "$f"; done
    echo vault-open.service ;;
  --automounts)
    for f in $(awk '$1 !~ /^#/ && $4 ~ /x-systemd\.automount/ { print $2 }' /etc/fstab); do
      for v in $vault $binds; do [ "$f" = "$v" ] && systemd-escape -p --suffix=automount "$f"; done
    done ;;
  --mountpoint)
    echo "$vault" ;;
  *)
    printf '%s\n' $vault $binds ;;
esac
