# Outline

**Outline** is a fast, polished team knowledge base and wiki — think of it as a
self-hosted Notion/Confluence for documentation, runbooks, meeting notes and an
internal handbook. Documents are written in Markdown, organised into
*collections*, richly searchable, and support real-time collaborative editing,
comments, nested documents, and slash-command blocks. For a homelab it's an
excellent place to keep your own ops journal, service configs, and "how did I
set this up again?" notes in one searchable, linkable home.

The one thing to know up front: **Outline does not have local username/password
login.** It authenticates exclusively through an **SSO / OIDC provider**. That
makes it a natural capstone for the edge/identity stack from earlier days — you
log into your wiki through your own **Keycloak**, **Authentik**, or **Pocket-ID**.

## Image

<!-- drop the official Outline logo here: ../../assets/screenshots/outline-logo.png -->

## Official container image

- GitHub: <https://github.com/outline/outline>
- Docker Hub: <https://hub.docker.com/r/outlinewiki/outline>

## Deployment Notes

- **Three containers:** the Outline app (`outlinewiki/outline`) + **PostgreSQL**
  (document store) + **Redis** (sessions, websockets, background jobs). The app
  `depends_on` both being `service_healthy`.
- **Network split:** `frontend` + `backend`, with `backend: internal: true` so
  Postgres and Redis have **no route to the internet**. The app sits on both —
  it needs egress to reach your OIDC provider and fetch link/avatar previews.
- **Two required secrets** (`SECRET_KEY`, `UTILS_SECRET`) — generate each with
  `openssl rand -hex 32`. The app refuses to start without them (enforced via
  `${VAR:?}`).
- **Authentication is mandatory and external.** Fill the `OIDC_*` values in
  `.env` to point at your IdP. Register this callback URL in the provider:
  `${OUTLINE_URL}/auth/oidc.callback`. Without a configured provider there is no
  way to log in.
- **File uploads** go to local disk by default (`FILE_STORAGE=local`, the
  `outline_data` volume). S3-compatible object storage is also supported if you
  prefer.
- **Single HTTP interface** on port `3000`, published via the `LISTEN_ADDR`
  template. Outline expects to live behind a TLS-terminating reverse proxy
  (Traefik/Caddy) — set `OUTLINE_URL` to the public `https://` address.
- **Healthcheck:** the Node image ships no curl/wget, so the check is a small
  `node -e` one-liner hitting `/_health` (same "use what the image has" approach
  as Mealie's Python check). Postgres uses `pg_isready`; Redis uses `redis-cli
  ping`.
- **Database migrations** run automatically on container start. If you ever need
  to run them by hand:
  `docker compose exec outline yarn db:migrate --env=production-ssl-disabled`.
- **Secrets & limits externalised to `.env`:** pinned image tags, listen
  address/port, public URL, DB/Redis credentials, all OIDC settings, and
  memory/CPU/PID limits.

## Example Use

- A searchable **ops journal / homelab documentation** hub — one page per
  service, linked together, with your real config decisions written down.
- An **internal team handbook** or onboarding wiki, gated behind your own SSO so
  only your org can read it.
- **Meeting notes and runbooks** with real-time collaborative editing.
- A personal **second brain** / structured note store that you actually own.

## Hardening

House template applied:

- **Level 1 (always on):** `no-new-privileges` on all three services, pinned
  image versions, memory / CPU / PID limits.
- **Network segmentation (active):** `backend: internal: true` isolates Postgres
  and Redis from the internet (hardening #06). The app stays dual-homed because
  it genuinely needs egress (OIDC, previews) — a clean example of #06's "most
  containers don't need egress, but name the ones that do."
- **Auth at the edge:** pairs directly with #09 (reverse proxy + TLS) and #10
  (forward-auth / SSO) — Outline *is* an SSO-only app.

## Thanks

To the [Outline](https://github.com/outline/outline) team for a genuinely
delightful open-source wiki.

## Links

- Project: <https://github.com/outline/outline>
- Docs & self-hosting guide: <https://docs.getoutline.com>
- Docker image: <https://hub.docker.com/r/outlinewiki/outline>
