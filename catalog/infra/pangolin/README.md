# Pangolin

**Pangolin** is a self-hosted **tunneled reverse proxy** — an open-source
alternative to Cloudflare Tunnel / Tailscale Funnel. A small **VPS** runs
Pangolin and holds the public IP; your private services (at home, behind CGNAT,
on a laptop) **dial out** to it over WireGuard. Pangolin then publishes those
services on real domains with TLS — **without you opening a single inbound port
at home**. It gives you a dashboard, per-resource access rules, and built-in SSO.

- **Images:** `fosrl/pangolin:1.27.2` + `fosrl/gerbil:1.6.0` + `traefik:v3.8.0` + Badger plugin `v1.8.0`
- **Category:** infra
- **Public ports (on the VPS):** `80`, `443`, `51820/udp`, `21820/udp`



<p align="center">
  <img src="../../../assets/logos/pangolin.svg" width="180">
</p>

<br>


---

## Why run it

- **Expose home services safely.** No port-forwarding, no dynamic-DNS gymnastics,
  no inbound hole in your home firewall. The tunnel is outbound-only.
- **Beats CGNAT.** If your ISP gives you no public IP, this is the clean fix.
- **Identity-aware.** Unlike a raw tunnel it adds auth/SSO in front of resources
  (the Badger plugin), so you choose what's public vs login-gated (hardening/10).
- Different job from **Headscale** (day before): Headscale builds a private mesh
  *between your devices*; Pangolin *publishes a service to the public internet*
  through a VPS. One is "my devices talk to each other," the other is "the world
  reaches my app."

---

## Architecture (the point of the day)

```
   internet ──https──► VPS: [ Gerbil :80/443/51820udp ]
                              │  (Gerbil owns the public ports + the WireGuard server)
                              ├─ Traefik  (runs INSIDE Gerbil's netns, does the proxying)
                              └─ Pangolin (dashboard/API; writes Traefik's config)
                                     ▲
                                     │ WireGuard tunnel (outbound from your site)
                        home/private: [ newt client ] ──► your app :xxxx
```

- **Pangolin** = the brain: UI, API, user/resource DB, and it *generates Traefik's
  configuration* from what you define.
- **Gerbil** = the WireGuard tunnel server; it owns the only public ports.
- **Traefik** = the actual reverse proxy, sharing Gerbil's network namespace.
- On each private site you run **newt** (Pangolin's tunnel client) which connects
  out to Gerbil — that's how traffic reaches your app with nothing exposed at home.

---

## Install (read this — don't just `up -d` this file)

Pangolin ships an **installer** that asks for your domain + admin e-mail and
**generates the `./config` tree** (its `config.yml`, the Traefik static/dynamic
config, the Badger plugin wiring, the ACME resolver). That generated config is
what the three containers above actually read.

```bash
# on the VPS, pointed at a domain whose A record is the VPS IP
mkdir pangolin && cd pangolin
curl -fsSL https://digpangolin.com/get-installer.sh | bash   # inspect it first
./installer                      # answers -> writes ./config + a docker-compose.yml
docker compose up -d
```

This repo's `docker-compose.example.yml` is a **readable reference** so you
understand what the installer produced and how the pieces fit — pin the versions,
read the topology, then let the installer own the `./config` generation.

---

## Security

- **Outbound-only tunnel** = your home attack surface stays zero inbound.
- **Gerbil holds `NET_ADMIN` + `SYS_MODULE`** because it *is* a WireGuard server —
  a genuine case where capabilities can't be dropped (contrast the sandboxing
  entries 24–25: when a privilege is truly required, shrink blast radius elsewhere
  — here, the tunnel host is a disposable VPS, not your home box).
- The VPS is internet-facing: lock it at the **cloud firewall / nftables**, not
  just UFW — Docker's published ports bypass UFW (hardening/07).
- Put login-gating in front of anything not meant to be fully public (Badger / SSO).

---

## Caveats

- **Needs a public VPS + a domain** pointed at it. This is not a LAN-only tool.
- **Back up `./config` before every upgrade.** Upstream warns downgrades are hard
  once the app-data migrates — pin the version and read release notes first.
- The authoritative config comes from the **installer**; hand-writing `config.yml`
  is possible but fiddly and version-sensitive.
- It bundles its own Traefik — don't also point your standalone Traefik (day 1) at
  the same ports on that host.
