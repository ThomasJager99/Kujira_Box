# Bazarr

**Bazarr** is the subtitle companion to **Radarr** and **Sonarr**. Where Radarr
manages your movies and Sonarr your TV, Bazarr watches those same libraries and
**automatically finds, downloads, and keeps subtitles in sync** — in the exact
languages you choose, from dozens of subtitle providers (OpenSubtitles,
Podnapisi, Subscene-style sources, and more). It's the piece that means you
never again stop a movie to go hunting for an `.srt` file: Bazarr has already
fetched it, named it correctly, and dropped it next to the video so your media
player (Jellyfin) picks it up on its own.

Bazarr is part of the **\*arr / Servarr automation stack**: Jellyseerr requests
→ Radarr/Sonarr grab the media → Prowlarr feeds the indexers → the downloader
fetches it → **Bazarr adds the subtitles** → Jellyfin plays it. It plugs into
Radarr and Sonarr over their APIs and inherits their library layout.


<p align="center">
  <img src="../../../assets/logos/bazarr.svg" width="180">
</p>

<br>



## Official container image

- GitHub (LinuxServer): <https://github.com/linuxserver/docker-bazarr>
- Upstream project: <https://github.com/morpheus65535/bazarr>

## Deployment Notes

- **One container** (`lscr.io/linuxserver/bazarr`), LinuxServer.io image — same
  `PUID`/`PGID`/`TZ` convention as Radarr/Sonarr/Prowlarr, so it runs as *your*
  user and the files it writes are owned correctly.
- **Paths must line up with Radarr and Sonarr.** This is the one thing to get
  right: mount the same host media tree under the **same container paths** you
  use for Radarr (`/movies`) and Sonarr (`/tv`). Bazarr receives each file's
  path from the \*arr APIs and needs to see the file at that exact path to write
  the subtitle beside it.
- **Media mounts are read-WRITE.** Unlike Jellyfin (which mounts media `:ro`),
  Bazarr writes `.srt` files *next to* each video, so `/movies` and `/tv` can't
  be read-only here.
- **Config/state** lives in the `bazarr_config` volume (`/config`) — back this
  up (provider logins, language profiles, history).
- **Single HTTP interface** on port `6767`, published via the `LISTEN_ADDR`
  template. Put it behind your reverse proxy.
- **Healthcheck:** busybox `wget` against the web root (LSIO images ship
  busybox).
- **No secrets in `.env`.** Provider credentials and the Radarr/Sonarr API keys
  are entered in Bazarr's own UI on first run (Settings → Sonarr / Radarr /
  Providers).
- **Limits & listen address externalised to `.env`**, plus the pinned image tag
  and the two media paths.

## Example Use

- **Hands-off subtitles** for your whole library in, say, English + German —
  Bazarr backfills existing files and grabs subs for new downloads automatically.
- **Sync correction** — Bazarr can fix subtitles that are offset from the audio.
- **Per-series / per-movie language profiles** — different subtitle languages
  for different content.
- **Upgrade over time** — it keeps looking for better subtitle versions and
  replaces poor ones.

## Setup order

1. Have Radarr and Sonarr running with libraries configured.
2. In Bazarr → Settings → **Sonarr** and **Radarr**: enter each one's address
   (`http://sonarr:8989`, `http://radarr:7878` if on the same Docker network)
   and API key.
3. Settings → **Languages**: define language profiles and assign them.
4. Settings → **Providers**: add subtitle sources (many need a free account).

## Hardening

- **Level 1 (always on):** `no-new-privileges`, pinned LSIO tag, memory / CPU /
  PID limits.
- **Level 2/3 (commented):** LSIO images run an s6 init as root and write across
  `/config`, so `read_only` / `cap_drop:[ALL]` need testing first — left
  commented, consistent with the other \*arr entries. See hardening #03/#04.

## Thanks

To [morpheus65535](https://github.com/morpheus65535) and the Bazarr project, and
to [LinuxServer.io](https://www.linuxserver.io/) for the container image.

## Links

- Upstream: <https://github.com/morpheus65535/bazarr>
- Wiki: <https://wiki.bazarr.media>
- Image: <https://github.com/linuxserver/docker-bazarr>
