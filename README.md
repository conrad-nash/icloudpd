# ☁️ Custom Multi-Account iCloudPD Docker Container

Lightweight wrapper around [`icloudpd/icloudpd`](https://github.com/icloud-photos-downloader/icloud_photos_downloader) designed for **Unraid** that syncs multiple iCloud Photos accounts on a schedule, separates screenshots into a dedicated directory, switches automatically from full initial sync to fast incremental sync (`--until-found 50`), and normalizes file ownership (`99:100` / `nobody:users`).

## Setup

1. Create `config/accounts.conf` based on `accounts.conf.example`:
   ```
   # name|apple_id|target_dir|cookie_dir|screenshot_dir
   Alice|alice@example.com|/data/Alice|/cookies/Alice|/screenshots/Alice
   ```
2. Build and run:
   ```bash
   docker build -t icloudpd-custom:latest .
   docker run -d \
     --name icloudpd \
     --restart unless-stopped \
     -e SYNC_INTERVAL=21600 \
     -e TZ=Europe/London \
     -v /mnt/user/appdata/icloudpd/config:/config \
     -v /mnt/user/appdata/icloudpd/cookies:/cookies \
     -v /path/to/photos/Alice:/data/Alice \
     -v /path/to/screenshots:/screenshots \
     icloudpd-custom:latest
   ```
3. Authenticate each account once (creates cookies under `/cookies/<Name>`):
   ```bash
   docker exec -it icloudpd /app/icloudpd --username "alice@example.com" --cookie-directory "/cookies/Alice" --auth-only
   ```
