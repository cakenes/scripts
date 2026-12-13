#!/bin/sh
# List the vault folders from /etc/fstab (bind mounts of /mnt/vault/...).
#   vault-folders          folder paths
#   vault-folders --units  their mount units, then mnt-vault.mount (lock order)
folders=$(awk '$1 !~ /^#/ && $1 ~ "^/mnt/vault/" && $4 ~ /bind/ { print $2 }' /etc/fstab)

if [ "$1" = "--units" ]; then
  for f in $folders; do systemd-escape -p --suffix=mount "$f"; done
  echo mnt-vault.mount
else
  printf '%s\n' $folders
fi
