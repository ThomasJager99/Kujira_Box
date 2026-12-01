# Traefik

**Traefik** is a cloud-native reverse proxy and load balancer. Unlike a classic
proxy where you hand-write a config block per site, Traefik **watches the Docker
API and builds routes automatically** from labels on your containers. It also
requests and renews Let's Encrypt TLS certificates by itself. It is the piece
that turns `http://<ip>:<random-port>` sprawl into `https://app.example.com`.

- **Image:** `traefik:v3.8.0`
- **Category:** infra
- **Ports:** `80` (web), `443` (websecure), `8080` (dashboard, host-only)
- **Role:** the edge — everything else sits behind it on the `proxy` network


<p align="center">
  <img src="../../../assets/logos/traefik.svg" width="180">
</p>

<br>



---

## Why run it

- **Automatic HTTPS** — Let's Encrypt certs issued and renewed with zero cron.
- **Label-driven routing** — add a service, label it, it appears. No proxy reload.
- **One TLS termination point** — backends can speak plain HTTP on an internal
  network while the outside world only ever sees 443.
- **Middlewares** — rate-limit, compress, add security headers, chain forward-auth
  (SSO) in front of apps that have no auth of their own (hardening/10).

Traefik is the *dynamic* school of proxying. The Caddy package is the *declarative*
school (one file, no Docker socket) — worth running both to understand the trade.

---

## Files

| File | Purpose |
|------|---------|
| `docker-compose.example.yml` | The proxy service + the shared `proxy` network |
| `traefik.yml.example` | **Static** config: entrypoints, providers, ACME resolver |
| `.env.example` | Listen address + ports |
| `dynamic/` *(you create it)* | **Dynamic** config: middlewares, TLS options |

Two config surfaces is the thing to understand: **static** (`traefik.yml`, read
once at boot) vs **dynamic** (labels + the `dynamic/` dir, hot-reloaded).

---

## Quick start

```bash
cp docker-compose.example.yml docker-compose.yml
cp traefik.yml.example traefik.yml
cp .env.example .env

# edit traefik.yml -> set your real ACME e-mail
mkdir -p dynamic
touch acme.json && chmod 600 acme.json     # ACME refuses a world-readable store

docker compose up -d
docker compose logs -f traefik
```

Dashboard: `http://127.0.0.1:8080/dashboard/` (from the host only).

### Putting a service behind it

Any container joins the `proxy` network and opts in with labels:

```yaml
services:
  whoami:
    image: traefik/whoami
    networks: [proxy]
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.whoami.rule=Host(`app.example.com`)"
      - "traefik.http.routers.whoami.entrypoints=websecure"
      - "traefik.http.routers.whoami.tls.certresolver=letsencrypt"
      - "traefik.http.services.whoami.loadbalancer.server.port=80"
networks:
  proxy:
    external: true
```

Point `app.example.com` at your public IP, and Traefik fetches the cert on first hit.

---

## Security

Applied here (see `hardening/` for the full reasoning):

- **Level 1** — `no-new-privileges`, memory/CPU/PID limits, pinned version, capped logs.
- **Level 2** — `cap_drop: ALL` + only `NET_BIND_SERVICE` (the single cap needed
  to bind 80/443). Config and ACME store mounted read-only / least-writable.
- **Level 3 (commented)** — read-only root filesystem; and the **Docker socket
  proxy**, which is the important one:

> Traefik needs to read the Docker API to discover services, so this file mounts
> `/var/run/docker.sock:ro`. **Read-only is not safe** — read access to the socket
> still leaks every container's config and is a known privilege-escalation path
> (**hardening/08**). The commented `socket-proxy` block puts a read-only API
> filter (`CONTAINERS=1`, `POST=0`) between Traefik and the real socket. Use it
> for anything internet-facing.

Also:
- The **dashboard/API is bound to `127.0.0.1`** and served without auth. That is
  fine loopback-only. If you ever expose it, turn `api.insecure` off and front it
  with forward-auth.
- The HTTP entrypoint **force-redirects to HTTPS** (hardening/09).

---

## Caveats

- **`${ENV}` is not expanded in `traefik.yml`.** The static file takes literals
  only — the ACME e-mail goes in the file, not the `.env`.
- **Ports 80/443 must be free** on the host (stop any other web server first) and
  **reachable from the internet** for the Let's Encrypt HTTP challenge to succeed.
- **Rate limits** — test with the staging CA (commented in `traefik.yml`) before
  going live, or you can get your domain blocked for ~a week.
- **`acme.json` must be `chmod 600`** or Traefik refuses to use it.
- Back up `acme.json` (your certs) and your label definitions — that is the whole state.
