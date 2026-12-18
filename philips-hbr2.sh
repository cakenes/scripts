#!/bin/sh
# Force Philips 345E2 DP link to 4 lanes @ HBR2. Run by udev on hotplug and by
# philips-dpms-wake.sh on DPMS wake; the debugfs write retrains the link itself.
LINK="4 0x14"
LOG=/var/log/philips-hbr2.log

log() {
	printf '%s %s\n' "$(date '+%F %T')" "$1" >> "$LOG"
}

if [ -n "$1" ]; then
	set -- "/sys/class/drm/$1"
else
	set -- /sys/class/drm/card*-DP-*
fi

for c in "$@"; do
	grep -q 345E2 "$c/edid" 2>/dev/null || continue
	[ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
	name=${c##*-DP-}
	wrote=
	for f in /sys/kernel/debug/dri/*/DP-$name/link_settings; do
		if echo "$LINK" 2>/dev/null > "$f"; then
			log "DP-$name: link forced to '$LINK'"
			wrote=1
		fi
	done
	[ -n "$wrote" ] || log "DP-$name: link_settings write failed"
done