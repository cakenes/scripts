#!/usr/bin/env bash
# Launch GNOME Network Displays and send audio to the cast.
#
# Network Displays creates its own virtual sink and streams whatever plays
# into it, but leaves the default output alone, so casts are silent. This
# makes that sink the default while the app runs, then restores the output
# that was default before.

prev=$(pactl get-default-sink)

gnome-network-displays "$@" &
pid=$!

# The sink appears a moment after the app starts.
for _ in $(seq 50); do
    sink=$(pactl list short sinks | awk '$2 ~ /^gnome_network_displays/ {print $2; exit}')
    [ -n "$sink" ] && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.2
done
[ -n "$sink" ] && pactl set-default-sink "$sink"

wait "$pid"
status=$?

if [ -n "$prev" ] && pactl list short sinks | awk '{print $2}' | grep -qxF "$prev"; then
    pactl set-default-sink "$prev"
fi
exit "$status"
