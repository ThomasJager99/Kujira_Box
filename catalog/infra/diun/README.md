# Diun

Diun (**D**ocker **I**mage **U**pdate **N**otifier) watches the images your
containers are running and **tells you when a newer version is published** —
straight to ntfy, Telegram, email, a webhook, etc. Crucially, it **only
notifies**; it never auto-updates. That's the point: you stay in control and
decide when to pull, after reading the changelog — the opposite of a surprise
3 a.m. breaking update.

It's the natural companion to version-pinning: pins stop images drifting on their
own, and Diun makes sure a frozen pin doesn't quietly rot by telling you a patch
is available. Headless — no web UI, just a background watcher.


<p align="center">
  <img src="../../../assets/logos/diun.png" width="180">
</p>

<br>


## Official container image

[`crazymax/diun`](https://hub.docker.com/r/crazymax/diun) (also
`ghcr.io/crazy-max/diun`) — the project's own image. Pin a release tag (here
`4.34.0`).

## Deployment Notes

- **ntfy out of the box.** Set `DIUN_NTFY_TOPIC` (and a token if your instance
  needs auth) and updates land on your phone. Many other providers exist too.
- **Watch scope:** `DIUN_WATCHBYDEFAULT=true` watches every running container.
  Set it `false` to watch only containers you label `diun.enable=true` — handy
  if you only care about a few.
- **Schedule:** `DIUN_WATCH_SCHEDULE` is a built-in cron (default every 6 h) — no
  external cron job needed.
- **The Docker socket — mount it read-only.** Diun only *reads* (it lists your
  images/containers), so the compose mounts `docker.sock:ro`. As hardening entry
  08 warns, the socket is powerful even read-only-ish; for the safest setup, run
  a **socket-proxy** (`tecnativa/docker-socket-proxy`) exposing only the
  image/container read endpoints, and point `DIUN_PROVIDERS_DOCKER_ENDPOINT` at
  the proxy instead of the raw socket.
- **No ports, no web UI.** It's a notifier; `restart: unless-stopped` keeps it
  running. The `diun-data` volume holds the DB of already-seen images (so you're
  only pinged about genuinely new updates) — small but worth keeping.

## Example Use

```bash
cp docker-compose.example.yml docker-compose.yml
cp .env.example .env
# edit .env — set DIUN_NTFY_TOPIC (and token if needed)
docker compose up -d
docker compose logs -f diun   # watch the first scan run
```

Label a container to watch it explicitly (if `WATCHBYDEFAULT=false`):
```yaml
labels:
  - "diun.enable=true"
```

## Thanks

Thanks to [CrazyMax](https://github.com/crazy-max/diun) for a focused,
do-one-thing-well update notifier.

## Links

- Project / docs: https://crazymax.dev/diun/
- Source: https://github.com/crazy-max/diun
- ntfy notifications: https://crazymax.dev/diun/notif/ntfy/
