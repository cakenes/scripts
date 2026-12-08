#/bin/bash

for c in $(pct list | awk 'NR>1 {print $1}'); do
    echo "Updating $c..."
    pct exec $c -- bash -c "apt update && apt -y upgrade"
    pct exec $c -- bash -c "reboot"
done
