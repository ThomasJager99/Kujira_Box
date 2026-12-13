# Bitwarden (official self-host — "lite")

**Bitwarden** is the well-known open-source password manager: encrypted vaults
for passwords, passkeys, notes, cards and identities, with first-party apps for
every platform (desktop, browser extensions, iOS, Android, CLI) and features
like Bitwarden Send, organizations and secure sharing. This package runs the
**official Bitwarden server** — the real .NET stack behind the Bitwarden cloud —
on your own hardware, in its single-container **"lite"** form.

> **"lite" = formerly "Bitwarden Unified".** The unified single-container
> deployment left beta in **December 2025** and was renamed **Bitwarden lite**.
> At the same time the image moved off Docker Hub to the GitHub Container
> Registry — the image is now **`ghcr.io/bitwarden/lite`** (the old
> `bitwarden/self-host` Unified beta tag is retired). lite is intended for
> **personal use and home-labs**, not business deployments.

### Bitwarden vs Vaultwarden

You already have **Vaultwarden** (`apps/vaultwarden/`) in this catalog. This is
not a duplicate — it's the deliberate counterpart:

| | Bitwarden (this) | Vaultwarden |
|---|---|---|
| Codebase | Official Bitwarden **.NET server** | Independent **Rust** re-implementation of the API |
| Footprint | Heavier (multiple services in one container) | Very light (single small binary) |
| Clients | Official Bitwarden apps | The **same** official Bitwarden apps |
| Install prereq | Needs an installation ID + key | None |
| Good for | "I want the real upstream server" | "I want the API with minimal resources" |

Same official clients work against both. Running both side by side is a nice
portfolio story: *same product, two very different server implementations.*



<p align="center">
  <img src="../../../assets/logos/bitwarden.svg" width="180">
</p>

<br>



## Official container image

- Image: `ghcr.io/bitwarden/lite`
- Docs: <https://bitwarden.com/help/install-and-deploy-lite/>
- Source: <https://github.com/bitwarden/self-host>

## Before you start — installation ID & key

The official server requires a free **installation ID** and **installation key**,
tied to your instance. Generate both here (needs an email):

- <https://bitwarden.com/host/>

Put them in `.env` as `BW_INSTALLATION_ID` and `BW_INSTALLATION_KEY`. **The
container will not start without them.**

## Deployment Notes

- **Single container** (`ghcr.io/bitwarden/lite`) bundling nginx + the Bitwarden
  .NET services. Unlike full Bitwarden, lite does **not** ship a database — you
  pick one with `BW_DB_PROVIDER`.
- **Database:** this package defaults to **SQLite** (`BW_DB_PROVIDER=sqlite`) —
  a single `vault.db` file inside the data volume, so the whole stack is one
  container. SQLite is fine for a personal/home-lab vault. To use
  **MySQL/MariaDB/PostgreSQL/SQL Server** instead, set `BW_DB_PROVIDER` + the
  `BW_DB_*` vars and uncomment the `db` service in the compose.
- **Persistent data:** one named volume at **`/etc/bitwarden`** — holds the
  SQLite DB, keys and (if used) TLS certs. **This is your only backup target**
  (and your whole vault), so back it up and keep it off-box too.
- **Ports:** internal **8080** (HTTP) and **8443** (HTTPS, only when SSL is
  enabled in-container). This package publishes 8080 and binds to
  **`127.0.0.1` by default** — a password manager holds everything, so keep it
  host-only and reach it through your reverse proxy.
- **TLS is effectively mandatory.** The Bitwarden clients refuse plain HTTP
  except on `localhost`. Two options:
  1. **Reverse proxy + TLS (recommended):** terminate HTTPS at NPM / Traefik /
     Caddy, keep `BW_ENABLE_SSL=false`, point `BW_DOMAIN` at the public
     `https://` URL. (hardening/network-and-access/09)
  2. **In-container TLS:** set `BW_ENABLE_SSL=true`, drop `ssl.crt` + `ssl.key`
     into `/etc/bitwarden` (or let it self-sign), and publish port 8443.
- **`BW_DOMAIN` must be the exact public URL** clients will use — it's baked
  into links and must match, or logins/redirects break.
- **Healthcheck:** curl on the API liveness endpoint `/alive` (the image ships
  curl), 90s start period since the .NET services boot slowly.
- **Resource footprint:** official minimum is ~200 MB RAM / 1 GB disk, but the
  full lite stack is comfortable around **1 GB RAM** (what this package limits
  to). Requires **Docker Engine 26+**.
- **First run:** open `BW_DOMAIN`, create your account (the first one), then
  consider `DISABLE_SIGNUPS=true` so nobody else can register.

## Example Use

- A fully self-hosted password manager running the **official upstream server**,
  with the polished first-party Bitwarden apps on every device.
- A **portfolio contrast piece** next to Vaultwarden: identical API and clients,
  two completely different server implementations and footprints.
- Family/personal vault with secure sharing via a small organization.

## Security / hardening

- **Host-only bind + reverse proxy + TLS** by default — don't expose the raw
  port to the LAN or internet (hardening/network-and-access/07, /09).
- **The `/etc/bitwarden` volume is your entire vault** (encrypted, but still) —
  back it up encrypted and restrict who can read it.
- **Keep `BW_INSTALLATION_*` and SMTP creds in `.env`**, never in the committed
  compose (hardening/supply-chain/14).
- Level-1 hardening (`no-new-privileges` + resource limits) is applied.
  `read_only` / `cap_drop: ALL` are intentionally **not** used — the lite image
  runs a supervisor + nginx + multiple .NET services as root internally and
  writes across the filesystem, so blanket Level-2/3 would break it. This is a
  case where you shrink blast radius with network posture and backups rather
  than with container caps.
- **Pin the image.** The docs run it untagged; pin `BITWARDEN_VERSION` to a real
  GHCR tag for reproducible deploys (hardening/supply-chain/20).

## Thanks

To the **Bitwarden** team for building and open-sourcing both the server and the
clients, and for providing a single-container "lite" deployment for self-hosters.

## Links

- Lite deployment guide: <https://bitwarden.com/help/install-and-deploy-lite/>
- Installation ID/key: <https://bitwarden.com/host/>
- Source: <https://github.com/bitwarden/self-host>
