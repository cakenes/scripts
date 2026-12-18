#!/bin/sh
# Re-apply the Philips DP link fix when the connector wakes from DPMS off.
# Power state changes emit no udev events, so poll the connector's dpms file.
prev=
while :; do
	state=
	for c in /sys/class/drm/card*-DP-*; do
		grep -q 345E2 "$c/edid" 2>/dev/null || continue
		[ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
		state=$(cat "$c/dpms" 2>/dev/null)
		break
	done
	if [ "$state" = On ] && [ -n "$prev" ] && [ "$prev" != On ]; then
		/usr/local/bin/philips-hbr2.sh
	fi
	prev=$state
	sleep 1
done