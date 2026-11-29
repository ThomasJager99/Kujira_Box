# wg-easy

wg-easy is the easiest way to run your own **WireGuard VPN**: a single container
that runs the VPN server *and* gives you a web UI to add clients, show QR codes
for phones, enable/disable peers, and see who's connected. WireGuard itself is
fast and modern; wg-easy removes the fiddly manual config-file juggling.

Use it to reach your homelab securely from outside (phone, laptop) without
exposing each service to the internet, or to route your devices through home.


<p align="center">
  <img src="../../../assets/logos/Wireguard-ClientConfiguration.jpg" width="180">
</p>

<br>


## Official container image

[`ghcr.io/wg-easy/wg-easy`](https://github.com/wg-easy/wg-easy/pkgs/container/wg-easy)
— the project's own image. **Pin the major tag** (`15`) as the project
recommends; avoid `latest` (it still points at the old v14).

## Deployment Notes

- **`INIT_HOST` is required** — the public IP or domain clients dial in to. Set
  it before first start.
- **Forward UDP 51820 on your router.** The tunnel port must be reachable from
  the internet; that's the one port you expose. The web UI stays private.
- **Admin password:** current wg-easy (v15) sets it in a **web setup wizard** on
  first launch — not via `PASSWORD_HASH` like old versions. (You can pre-seed it
  unattended with the `INIT_*` vars — see the compose comments.)
- **Keep the web UI off the internet.** `LISTEN_ADDR=127.0.0.1` keeps `51821`
  host-only; reach it via your reverse proxy with auth (hardening 09/10). The UI
  manages your VPN — don't expose it.
- **It needs privileges, and that's fine.** A VPN must create network interfaces
  and load a kernel module, so it requires `NET_ADMIN` + `SYS_MODULE` and the two
  `sysctls`. You can't drop these — see the hardening note below.

## A note on hardening (Level 3)

Most entries in this series push you to drop capabilities and run read-only. A
VPN is the honest exception: it genuinely needs `NET_ADMIN`/`SYS_MODULE`. The
right response isn't a fake "hardened" config that breaks — it's to **shrink the
blast radius another way**: keep the UI host-only, put auth in front, pin the
image by digest (hardening 20), and monitor it. Knowing *when a privilege is
actually required* is as much a part of hardening as dropping it when it isn't.

## Example Use

```bash
cp docker-compose.example.yml docker-compose.yml
cp .env.example .env
# edit .env — set INIT_HOST to your public IP/domain
docker compose up -d
# open http://<host>:51821 → finish the setup wizard (set admin user/password)
# → add a client → scan the QR code with the WireGuard app on your phone
```

## Thanks

Thanks to the [wg-easy](https://github.com/wg-easy/wg-easy) project for making
WireGuard approachable.

## Links

- Project / docs: https://wg-easy.github.io/wg-easy/latest/
- Source: https://github.com/wg-easy/wg-easy
- WireGuard: https://www.wireguard.com/
