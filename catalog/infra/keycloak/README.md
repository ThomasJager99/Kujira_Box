# Keycloak

**Keycloak** is an open-source **identity and access management** server — the
thing that holds your users and issues logins to everything else. It speaks
**OpenID Connect, OAuth2 and SAML**, and gives you realms, users, groups, roles,
multi-factor auth, and federation to LDAP / Active Directory / social providers.
Point your apps at Keycloak and you get **single sign-on** plus one place to
disable an account.

- **Images:** `quay.io/keycloak/keycloak:26.8.2` + `postgres:16-alpine`
- **Category:** infra
- **Port:** `8080` (HTTP, host-only; meant to live behind a TLS proxy)
- **Pairs with:** Traefik/Caddy (the TLS edge) and hardening/10 (forward-auth SSO)


<p align="center">
  <img src="../../../assets/logos/keycloak.svg" width="180">
</p>

<br>


---

## Why run it

- **One identity source** for the whole homelab — no per-app user tables.
- **SSO** — log in once, reach every app; revoke once, lose access everywhere.
- **It's the enterprise standard.** Running Keycloak (realms, clients, OIDC flows)
  is a line that carries real weight on a DevOps/IAM CV — more so than the
  lighter-weight IdPs. Authentik is the friendlier cousin; Keycloak is the one
  interviewers recognise.

Keycloak is an **IdP** (it *authenticates*). A reverse-proxy forward-auth
(hardening/10) is what puts that login *in front of* an app that has no auth of
its own. Different jobs — you usually run both.

---

## Architecture

```
            :443 (TLS)            proxy net            backend net (internal)
 browser ───────────────► Traefik/Caddy ──► Keycloak :8080 ──► PostgreSQL :5432
                                                 │
                                          mgmt :9000 /health /metrics
```

- **Keycloak** needs a real database for production — H2/dev mode loses everything.
- **PostgreSQL** sits on an `internal` network: reachable by Keycloak, by nothing
  from the edge (hardening/06).
- **TLS is terminated at the proxy.** Keycloak runs plain HTTP internally and
  trusts `X-Forwarded-*` from that proxy only.

---

## Quick start

```bash
cp docker-compose.example.yml docker-compose.yml
cp .env.example .env
# edit .env: set both passwords + KC_HOSTNAME

docker network create proxy          # once, shared with the proxy stack
docker compose up -d
docker compose logs -f keycloak      # wait for "Running the server in ... mode"
```

1. Open the admin console (via the proxy at `KC_HOSTNAME`, or `http://127.0.0.1:8080`
   for first-run) and log in with the bootstrap admin.
2. Create a **realm** for your apps (don't use `master` for users).
3. Create a **client** per app (OIDC), copy its client-id/secret into the app.
4. **Remove** `KC_BOOTSTRAP_ADMIN_*` from `.env`, create a real admin user, `up -d`.

---

## Security

- **Level 1** — `no-new-privileges`, memory/CPU/PID limits, pinned versions, capped logs.
- **Network split** — Postgres on an `internal` network with no outbound route;
  only Keycloak can reach it.
- **Required secrets** — every password uses `${VAR:?}`, so the stack refuses to
  start with a blank value instead of booting insecurely.
- **Bootstrap admin is temporary** — it exists only to create your real admin,
  then it comes out of `.env`.
- **`KC_PROXY_HEADERS: xforwarded`** trusts forwarding headers — only ever expose
  Keycloak *through* your proxy, never bind :8080 to the LAN directly, or those
  headers can be spoofed.

Healthcheck note: the Keycloak image is **distroless** — no shell, no curl — so
there is no in-container healthcheck. Health is at `:9000/health/ready`; watch it
from Gatus / Uptime-Kuma (the observability track). Postgres has its own `pg_isready`
check, which is what `depends_on` gates on.

---

## Caveats

- **Hostname v2 is strict.** If logins redirect wrong or assets 404, `KC_HOSTNAME`
  doesn't match the URL you actually browse. Set it to the exact public URL. For a
  quick LAN test set `KC_HOSTNAME=http://<lan-ip>:8080`.
- **`start` rebuilds on every boot** (a few extra seconds) and logs a hint to run
  `kc.sh build` for an `--optimized` image. Fine for a homelab; optimise later.
- **Back up the database**, not a volume of Keycloak — all state (realms, users,
  clients) lives in Postgres. Also export each realm's JSON for config-as-code.
- **Memory** — the JVM is hungry; the 1 GB limit is a floor, raise it under load.
- Put it behind TLS before any real use — tokens over plain HTTP are a non-starter.
