#!/bin/bash
# Sway lid switch handler: lid.sh on|off|toggle
# ("toggle" is for the laptop's display-switch key: panel off if on, on if off)
# Only turn the internal panel off when another output is active, so a
# laptop-only session never ends up with no screen (logind then suspends).
INTERNAL=eDP-1
# "auto": read the current lid state (used at login and on config reload)
if [ "$1" = auto ]; then
  grep -q closed /proc/acpi/button/lid/*/state 2>/dev/null && set -- on || set -- off
fi
if [ "$1" = toggle ]; then
  swaymsg -t get_outputs -r | jq -e ".[] | select(.name == \"$INTERNAL\") | .active" >/dev/null && set -- on || set -- off
fi

case "$1" in
  on)
    others=$(swaymsg -t get_outputs -r | jq "[.[] | select(.active and .name != \"$INTERNAL\")] | length")
    [ "${others:-0}" -gt 0 ] && swaymsg "output $INTERNAL disable"
    ;;
  off)
    swaymsg "output $INTERNAL enable"
    ;;
esac
