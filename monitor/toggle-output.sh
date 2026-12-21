#!/bin/bash
# Toggle a sway output on/off. Usage: toggle-output.sh <connector>
out=$1
[ -z "$out" ] && { echo "usage: $0 <connector>" >&2; exit 1; }
active=$(swaymsg -t get_outputs -r | jq -r --arg n "$out" '.[] | select(.name==$n) | .active')
if [ "$active" = true ]; then
  swaymsg "output $out disable"
else
  swaymsg "output $out enable"
fi