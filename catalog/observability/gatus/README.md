# Gatus

**Gatus** is a lightweight, developer-friendly health dashboard and status
page. You describe the things you care about — websites, APIs, TCP ports, DNS
records, hosts to ping, even other containers — as a list of *endpoints* with
*conditions* (`[STATUS] == 200`, `[RESPONSE_TIME] < 800`, `[CERTIFICATE_EXPIRATION] > 240h`),
and Gatus checks them on a schedule, shows the results on a clean public status
page, and fires alerts when something breaks. It is a single tiny Go binary with
no external dependencies, which makes it fast to run and trivial to reason about
— a good fit for a homelab or a small team that wants an at-a-glance "is
everything up?" board plus a notification when it isn't.

Unlike a poller you click through a UI to configure, Gatus is **configured as
code**: everything lives in a YAML file you keep under version control. That
makes your monitoring reproducible and reviewable, and it pairs naturally with
the rest of a GitOps-style homelab.


<p align="center">
  <img src="../../../assets/logos/gatus.svg" width="180">
</p>

<br>


## Official container image

- GitHub: <https://github.com/TwiN/gatus>
- Docker Hub: <https://hub.docker.com/r/twinproduction/gatus>

## Deployment Notes

- **One container** (`twinproduction/gatus`), built `FROM scratch` — just the
  static Go binary, no shell. It is small, fast, and has almost no attack
  surface.
- **Configuration as code.** The compose file mounts `./config` into `/config`
  **read-only**; Gatus merges every `*.yaml` it finds there. Start from
  [`config/config.yaml.example`](config/config.yaml.example): copy it to
  `config/config.yaml` and define your endpoints. No admin UI, no database to
  seed — the file *is* the configuration.
- **Persistence.** By default Gatus keeps results in memory and loses history on
  restart. The example config sets `storage.type: sqlite` with
  `storage.path: /data/data.db`, writing to the named volume `gatus_data` so
  your uptime history survives restarts.
- **Single HTTP interface** on port `8080` — this serves both the status page
  and the `/health` endpoint. Published via the `LISTEN_ADDR` template so you
  can bind it to `127.0.0.1` and put it behind your reverse proxy
  (homelab-tools/traefik or caddy).
- **No in-container healthcheck.** The scratch image ships no shell or HTTP
  client, so there is nothing to run a Docker `healthcheck` with (same situation
  as other distroless images in this catalog). Gatus serves its own `/health`
  on `:8080` — watch *that* externally. There's a nice symmetry here: Gatus is
  the thing that watches everything else.
- **Alerting.** The example config wires alerts into your existing
  [ntfy](../ntfy/) instance via `${VAR}` substitution, so no tokens live in the
  committed config file — they come from `.env`. Gatus also supports Slack,
  Discord, email, PagerDuty, Telegram, Teams, generic webhooks, and more.
- **Secrets & limits externalised to `.env`:** image tag (pinned, not `latest`),
  listen address, port, timezone, memory/CPU/PID limits, and the ntfy
  URL/topic/token.
- **Egress required.** Gatus has to reach the things it monitors, so it stays on
  a normal bridge network (not `internal: true`).

## Example Use

- A single public **status page** for your self-hosted services, shared with
  housemates/teammates so they can see what's down without asking you.
- **TLS-expiry early warning** — `[CERTIFICATE_EXPIRATION] > 240h` pings you ~10
  days before a certificate lapses, instead of finding out when a browser throws
  an error.
- **Response-time SLOs** — alert when an endpoint is *up but slow*
  (`[RESPONSE_TIME] < 800`), catching degradation before a full outage.
- **Mixed checks** — HTTP health endpoints, raw TCP ports (is Postgres
  listening?), ICMP pings (is the gateway reachable?), and DNS records, all on
  one board.
- **Phone alerts** through ntfy when something fails its threshold, and again
  when it recovers.

## Hardening

This package follows the series' house template:

- **Level 1 (always on):** `no-new-privileges`, pinned image version, and
  memory / CPU / PID limits.
- **Level 2/3 (commented, opt-in):** Gatus is an unusually clean `read_only`
  candidate — scratch image, single binary, config mounted `:ro`, all writes to
  the `/data` volume. The compose file shows `cap_drop: [ALL]` + `read_only:
  true` ready to uncomment. The one caveat is **ICMP** monitoring: `icmp://`
  endpoints need raw sockets, so add back exactly `NET_RAW` (and nothing else)
  if you use them. See `hardening/` entries #03 (capabilities), #04 (read-only
  rootfs), and #28 (seccomp) for the why.

## Thanks

To [TwiN](https://github.com/TwiN) and the Gatus contributors for a genuinely
pleasant, dependency-free monitoring tool.

## Links

- Project: <https://github.com/TwiN/gatus>
- Documentation (conditions, alerting providers, storage): the project README
- Docker image: <https://hub.docker.com/r/twinproduction/gatus>
