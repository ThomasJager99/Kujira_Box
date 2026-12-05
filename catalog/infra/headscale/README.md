# Headscale

**Headscale** is an open-source, self-hosted implementation of the **Tailscale
control server** (the coordination plane). You keep using the official,
polished Tailscale apps on every device — but they log in to *your* Headscale
instead of Tailscale's cloud. The result is a private WireGuard mesh where your
devices find each other and connect **peer-to-peer**, with you owning the
coordination server and the keys.

- **Image:** `headscale/headscale:v0.29.8`
- **Category:** infra
- **Ports:** `8080` (coordination/API, host-only behind proxy), `9090` (metrics)
- **Files:** compose + `config/config.yaml` + `.env` + README


<p align="center">
  <img src="../../../assets/logos/headscale.svg" width="180">
</p>

<br>



---

## Why run it

- **Your own Tailnet.** Same magic as Tailscale (NAT traversal, MagicDNS,
  per-device keys, ACLs) without depending on their SaaS or its free-tier limits.
- **Great resume signal.** "Self-hosted the Tailscale control plane" shows you
  understand WireGuard, coordination servers, DERP relays and mesh networking —
  not just clicking a VPN on.
- **Pairs with your interests.** You already run a WireGuard chain (RB5009 + VPS)
  and built **wg-easy**. The contrast is the lesson:
  - **wg-easy** = one WireGuard *server*, clients dial in to it (hub-and-spoke).
  - **Headscale** = a *control plane* that lets every device mesh directly with
    every other (peer-to-peer), using the Tailscale clients.

---

## Quick start

```bash
cp docker-compose.example.yml docker-compose.yml
cp .env.example .env
cp config/config.yaml.example config/config.yaml
# edit config/config.yaml -> set server_url to your real HTTPS hostname

docker network create proxy
docker compose up -d
docker compose logs -f headscale
```

Headscale has **no web UI** — you drive it with its CLI via `docker exec`:

```bash
# create a user (namespace) and a device-enrolment key
docker exec headscale headscale users create alice
docker exec headscale headscale preauthkeys create --user alice --reusable --expiration 24h

# on a device: install the normal Tailscale client, then
#   tailscale up --login-server https://headscale.example.com --authkey <key>

docker exec headscale headscale nodes list     # see the mesh
```

(There is a community **headscale-ui** / **headplane** web frontend if you want
one — a separate container pointed at Headscale's API; not included here.)

---

## Security

- **Level 1** — `no-new-privileges`, memory/CPU/PID limits, pinned version, capped logs.
- Config is mounted **read-only**; all state (SQLite DB + Noise/private keys) is
  in the `headscale-data` volume — **back it up**, it is the identity of your tailnet.
- Metrics and gRPC are pinned to loopback; only :8080 goes through the proxy.
- The real VPN traffic is **WireGuard, peer-to-peer and end-to-end encrypted** —
  Headscale only coordinates keys and routes, it does not see your packets.

---

## Caveats

- **Needs a TLS reverse proxy + real domain.** Clients connect to `server_url`
  over HTTPS; that is where Traefik/Caddy come in. No cert, no tailnet.
- **No in-container healthcheck** — the image is distroless (no shell/curl).
  Watch `server_url/health` from Gatus / Uptime-Kuma instead.
- **DERP / NAT traversal:** this config uses Tailscale's public DERP relays so
  hole-punching works out of the box. You can host your own relay later.
- **Version skew:** keep an eye on the Tailscale *client* versions vs Headscale —
  very new clients occasionally need a newer Headscale. Pin both deliberately.
- **ACLs** (who can reach whom) are a policy file worth setting once the mesh grows.
