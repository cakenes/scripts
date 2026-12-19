#!/bin/bash
# Array of local paths to watch
watch_paths=(
    "/backup/reolink/backyard"
    "/backup/reolink/driveway"
    "/backup/reolink/doorbell"
)

# Array of corresponding remote paths
remote_paths=(
    "mega:backup/backyard"
    "mega:backup/driveway"
    "mega:backup/doorbell"
)

# Loop through each watch path and set up inotifywait
for i in "${!watch_paths[@]}"; do
    watch_path="${watch_paths[$i]}"
    remote_path="${remote_paths[$i]}"

    inotifywait -m -r -e close_write --format '%w%f' "$watch_path" | while read new_file
    do
        echo "New file detected: $new_file"
        rclone copy "$new_file" "$remote_path"
    done &
done

# Wait for all background processes to complete
wait
