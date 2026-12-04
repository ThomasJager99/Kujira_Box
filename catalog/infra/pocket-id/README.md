# Pocket ID

**Pocket ID** is a minimal **OIDC provider** with one defining choice: it logs
people in with **passkeys only** — no passwords, ever. A user registers a
WebAuthn passkey (Touch ID, Face ID, Windows Hello, a YubiKey, their phone) and
that is the whole login. Point your apps at Pocket ID over OpenID Connect and
you get single sign-on with phishing-resistant auth and almost no moving parts.

- **Image:** `ghcr.io/pocket-id/pocket-id:v2.19.3`
- **Category:** infra
- **Port:** `1411` (host-only; must live behind an HTTPS proxy)
- **Pairs with:** Traefik/Caddy (the mandatory TLS edge), hardening/10 (forward-auth)


<p align="center">
  <img src="../../../assets/logos/pocket-id-light.svg" width="180">
</p>

<br>


---

## Why run it

- **Passwordless by design.** No password database to leak, no reset flow, no
  brute force. Passkeys can't be phished.
- **Tiny.** One container, SQLite, ~60 MB RAM. Where Keycloak is the enterprise
  heavyweight and Authentik the mid-weight, Pocket ID is the featherweight — the
  right pick when you just want OIDC SSO for a handful of homelab apps.
- **Clean admin UI** for creating OIDC clients and users.

It is an **IdP** (it authenticates). Run it as the login behind forward-auth
(hardening/10) for apps that have no auth of their own, or wire apps to it
directly via OIDC. The Keycloak package is the same job at enterprise scale —
build both to feel the trade between "powerful" and "simple."

---

## Quick start

```bash
cp docker-compose.example.yml docker-compose.yml
cp .env.example .env
# edit .env: set APP_URL to your real HTTPS hostname

docker network create proxy          # once, shared with the proxy stack
docker compose up -d
docker compose logs -f pocket-id
```

First run: open `APP_URL`, the setup creates the first admin, register your
passkey, then create OIDC clients (one per app) and users in the UI.

---

## Security

- **Level 1** — `no-new-privileges`, memory/CPU/PID limits, pinned version, capped logs.
- **Passwordless** removes the single biggest class of auth attack outright.
- All state is in the `pocket-id-data` volume (SQLite + the encryption key);
  back it up and the key stays with it.
- `TRUST_PROXY=true` means Pocket ID trusts `X-Forwarded-*` — so only ever expose
  it **through** your proxy, never bind :1411 to the LAN directly.

---

## Caveats

- **HTTPS is non-negotiable.** WebAuthn/passkeys only work over TLS, and the
  passkey is bound to the exact `APP_URL` host. No proxy + real domain = no login.
  (`http://localhost` is the one browser-allowed exception, for local poking.)
- **`APP_URL` must match exactly.** A wrong scheme, host, or port makes passkeys
  fail to register/verify with no obvious message — check this first when "login
  just doesn't work."
- **Pin the v2 major.** Upstream recommends pinning `v2` rather than `latest`;
  **v3 is coming with a redesigned UI and breaking changes** — read the release
  notes before jumping to it. This file pins the exact `v2.19.3`.
- **Have a recovery path.** Passwordless is great until you lose every passkey —
  keep the admin recovery option (a one-time code / second passkey) set up.
- For bigger needs (LDAP federation, SAML, fine-grained roles) reach for Keycloak
  or Authentik instead; Pocket ID deliberately stays small.
