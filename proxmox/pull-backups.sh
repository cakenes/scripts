#!/usr/bin/env bash
set -euo pipefail

NAME=cold-backup
MNT=/mnt/cold-backup

read -rp "Source storage [local]: " SRC
read -rp "LUKS device (e.g. /dev/disk/by-uuid/...): " DEV
[[ -n $DEV ]] || { echo "Device is required" >&2; exit 1; }
read -rp "Destination [$MNT]: " DST
SRC=${SRC:-local}
DST=${DST:-$MNT}

[[ -e /dev/mapper/$NAME ]] || cryptsetup open "$DEV" "$NAME"
mkdir -p "$MNT"
mountpoint -q "$MNT" || mount "/dev/mapper/$NAME" "$MNT"
trap 'umount "$MNT" && cryptsetup close "$NAME" && echo "Closed $NAME"' EXIT

mkdir -p "$DST"
# Newest backup per VMID (vzdump filenames sort by date)
pvesm list "$SRC" --content backup | awk 'NR>1 {print $NF, $1}' | sort |
  awk '{latest[$1]=$2} END {for (v in latest) print latest[v]}' |
  while read -r volid; do
    src=$(pvesm path "$volid")
    file=$(basename "$src")
    if [[ -e $DST/$file ]]; then
      echo "$file: already there"
    else
      echo "$file: copying"
      cp "$src" "$DST/.$file.tmp" && mv "$DST/.$file.tmp" "$DST/$file"
    fi
  done
