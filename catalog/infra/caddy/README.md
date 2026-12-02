# Caddy

**Caddy** is a web server and reverse proxy whose headline feature is
**automatic HTTPS**: name a host in the Caddyfile and Caddy obtains, installs
and renews its TLS certificate on its own — no ACME flags, no cron, no cert
files to manage. It is the *declarative* proxy: one human-readable file, read
top to bottom, with no Docker socket and no labels.

- **Image:** `caddy:2.11.9-alpine`
- **Category:** infra
- **Ports:** `80`, `443`, `443/udp` (HTTP/3)
- **Role:** the edge — a simpler alternative to Traefik


<p align="center">
  <img src="../../../assets/logos/caddy.svg" width="180">
</p>

<br>


---

## Why run it

- **Automatic HTTPS, truly zero-config** — certs on first request, renewed silently.
- **HTTP/3 (QUIC)** on by default.
- **One file you can actually read.** No API to watch, nothing dynamic to reason
  about — the config *is* the Caddyfile.
- **No Docker socket.** Caddy reaches backends by container name over the shared
  network, so it never touches the socket that Traefik needs (hardening/08). That
  is a genuine attack-surface win, and the main reason to pick it.

**Traefik vs Caddy, short version:** Traefik discovers services dynamically from
Docker labels — great for a fleet that changes a lot. Caddy is declarative and
static — great when you want the proxy config to be obvious and version-controlled.
Running both (different days) is the point: you learn both idioms.

---

## Files

| File | Purpose |
|------|---------|
| `docker-compose.example.yml` | The Caddy service + shared `proxy` network + cert volumes |
| `Caddyfile.example` | The site definitions (copy to `Caddyfile`) |
| `.env.example` | Listen address + ports |

---

## Quick start

```bash
cp docker-compose.example.yml docker-compose.yml
cp Caddyfile.example Caddyfile
cp .env.example .env

# edit Caddyfile -> set your real e-mail and your hostname(s)
docker compose up -d
docker compose logs -f caddy
```

Put a backend on the `proxy` network and reference it by name:

```yaml
services:
  whoami:
    image: traefik/whoami
    networks: [proxy]
networks:
  proxy:
    external: true
```

Then in the Caddyfile: `app.example.com { reverse_proxy whoami:80 }`.

---

## Security

- **Level 1** — `no-new-privileges`, memory/CPU/PID limits, pinned version, capped logs.
- **Level 2** — `cap_drop: ALL` + only `NET_BIND_SERVICE`; Caddyfile mounted read-only.
- **Level 3 (commented)** — read-only root filesystem (Caddy only writes to the
  `/data` and `/config` volumes plus `/tmp`).
- **No Docker socket** — nothing to proxy or lock down there, unlike Traefik.
- The security headers block in the Caddyfile (HSTS, `nosniff`, `X-Frame-Options`)
  applies defence-in-depth to every proxied app.

---

## Caveats

- **Back up the `caddy-data` volume.** It holds your certificates and the ACME
  account key. Lose it and every cert must be re-issued — into Let's Encrypt's
  rate limits.
- **Ports 80/443 must be free and internet-reachable** for the ACME challenge.
- **Test with the staging CA** (`acme_ca` line in the Caddyfile) before going live.
- HTTP/3 needs **UDP/443** open — easy to forget in a firewall rule that only
  allowed TCP.
- For a purely internal site with no public DNS, Caddy can issue from its own
  local CA instead — see the Caddy `tls internal` directive.
