#!/bin/sh
set -u

ln -sf /app/icloudpd /usr/local/bin/icloudpd

STOP_REQUESTED=0
trap 'STOP_REQUESTED=1; echo "[$(date -Iseconds)] Stop signal received, exiting..."; exit 0' TERM INT

has_cookies() {
    dir="$1"
    [ -d "$dir" ] || return 1
    for f in "$dir"/*; do
        [ -e "$f" ] || continue
        base=$(basename "$f")
        [ "$base" = ".initial_sync_done" ] && continue
        return 0
    done
    return 1
}

while [ "$STOP_REQUESTED" -eq 0 ]; do
    echo "[$(date -Iseconds)] Starting iCloud sync cycle..."
    while IFS='|' read -r name apple_id target_dir cookie_dir screenshot_dir || [ -n "${name:-}" ]; do
        case "${name:-}" in
            ""|\#*) continue ;;
        esac

        if ! has_cookies "$cookie_dir"; then
            echo "[$name] No auth cookies found yet — run: docker exec -it icloudpd /app/icloudpd --username \"$apple_id\" --cookie-directory \"$cookie_dir\" --auth-only"
            continue
        fi

        mkdir -p "$target_dir" "$screenshot_dir"

        if [ -f "$cookie_dir/.initial_sync_done" ]; then
            echo "[$name] Running incremental sync for $apple_id -> $target_dir (screenshots -> $screenshot_dir)..."
            /app/icloudpd \
                --username "$apple_id" \
                --directory "$target_dir" \
                --screenshot-directory "$screenshot_dir" \
                --cookie-directory "$cookie_dir" \
                --folder-structure "{:%Y/%Y-%m}" \
                --until-found 50 \
                --ignore-indexing-state \
                --no-progress-bar
            rc=$?
        else
            echo "[$name] Running initial full sync for $apple_id -> $target_dir (screenshots -> $screenshot_dir)..."
            /app/icloudpd \
                --username "$apple_id" \
                --directory "$target_dir" \
                --screenshot-directory "$screenshot_dir" \
                --cookie-directory "$cookie_dir" \
                --folder-structure "{:%Y/%Y-%m}" \
                --ignore-indexing-state \
                --no-progress-bar
            rc=$?
            if [ "$rc" -eq 0 ]; then
                touch "$cookie_dir/.initial_sync_done"
                echo "[$name] Initial full sync completed cleanly."
            else
                echo "[$name] Initial sync exited with code $rc."
            fi
        fi

        chown -R 99:100 "$target_dir" "$screenshot_dir"
    done < /config/accounts.conf

    interval="${SYNC_INTERVAL:-21600}"
    echo "[$(date -Iseconds)] Sync cycle finished. Sleeping ${interval}s..."
    sleep "$interval" &
    wait $!
done
