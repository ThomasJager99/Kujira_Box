# Lidarr

**Lidarr** is a music collection manager for Usenet and BitTorrent users — the *arr-family member for **music**, the audio counterpart to Sonarr (TV) and Radarr (movies). You tell it which artists or albums you want; it monitors indexers (through Prowlarr), grabs matching releases from your download client, then automatically imports, tags, renames and files the tracks into a clean library that a player like Navidrome or Jellyfin serves. It benefits anyone running a self-hosted music setup who wants new releases and back-catalogue gaps filled and organised without manual work.


<p align="center">
  <img src="../../../assets/logos/lidarr.svg" width="180">
</p>

<br>



## Official container image

- Image: [`lscr.io/linuxserver/lidarr`](https://docs.linuxserver.io/images/docker-lidarr/) (LinuxServer.io build)
- Upstream project: [github.com/Lidarr/Lidarr](https://github.com/Lidarr/Lidarr)
- Stable (master) release at time of writing: **3.1.6.5079** (2026-10-26).
  The `3.2.x` and `4.0.x` tags on GitHub are **develop pre-releases** — stick to master/stable unless you deliberately want the beta.

## Deployment Notes

- **One container, no database service.** Lidarr stores everything (settings + its SQLite DB) under `/config` — that volume (`lidarr_config`) is the single backup target.
- **PUID / PGID / TZ** follow the LinuxServer.io convention: set them to the host user that owns both `/config` **and** the music/downloads folders, so imported files get the right ownership.
- **Hardlinks & atomic moves — the one setting that matters.** Mount your library (`MUSIC_PATH` → `/music`) and your download folder (`DOWNLOADS_PATH` → `/downloads`) so that on the **host** they sit under **one common parent on the same filesystem** (e.g. `/srv/media/music` + `/srv/media/downloads`). Then importing a finished download is an instant hardlink or atomic move instead of a slow, space-doubling copy — and the original stays seeded. Split them across different mounts/filesystems and every import becomes a full copy.
- **Paths must match the download client.** Whatever path your download client (qBittorrent/SABnzbd) reports for a completed download must resolve to the same place inside Lidarr, or imports fail with "file not found". Keeping the whole stack on the shared `/downloads` layout solves this.
- **Single HTTP interface** on port `8686` (web UI + API). It ships with **no authentication** until you enable it in *Settings → General* — so bind `LISTEN_ADDR=127.0.0.1` and reach it through a reverse proxy (see `hardening/09`), or put it behind forward-auth (`hardening/10`).
- **Healthcheck** uses the image's busybox `wget` against `/ping` (no API key needed).
- **Resource limits** (`mem_limit`/`cpus`/`pids_limit`) and `no-new-privileges` are set as Level-1 hardening. `read_only` / `cap_drop:[ALL]` are left **commented** — the LinuxServer.io s6 init starts as root to drop privileges, so those break the container without careful cap give-backs. Reduce risk via the network and reverse proxy instead.
- **Config via the web UI**, not env: indexers come from Prowlarr (*Settings → Indexers* sync), the download client and media-management/naming are set in the UI on first run.

## Where it sits in the stack

```
Prowlarr (indexers) ──┐
                      ├─► Lidarr (music) ─► download client ─► import (hardlink) ─► /music ─► Navidrome / Jellyfin
Lidarr requests ──────┘        (qBittorrent / SABnzbd)
```

## Example Use

- Automatically grab new albums from artists you follow the moment a release appears.
- Backfill missing albums/tracks in an existing collection to a chosen quality.
- Standardise tags and folder/file naming across a messy music library.
- Feed a self-hosted Navidrome or Jellyfin music server with a tidy, growing library.

## Thanks

To the [Lidarr team](https://github.com/Lidarr/Lidarr) for the application and to [LinuxServer.io](https://www.linuxserver.io/) for maintaining the container image.

## Links

- Lidarr docs: https://wiki.servarr.com/lidarr
- LinuxServer image docs: https://docs.linuxserver.io/images/docker-lidarr/
- Docker Hub tags: https://hub.docker.com/r/linuxserver/lidarr/tags
