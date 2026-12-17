# PostgreSQL

**PostgreSQL** is the world's most capable open-source relational database. Most of the app stacks in this catalogue (Immich, Paperless-ngx, Authentik, Nextcloud, Linkwarden, …) ship their own throwaway `postgres` sidecar. This package is the opposite approach: **one standalone, tuned, backed-up Postgres server** that many apps share over a common Docker network, with a dedicated role and database per app. It benefits anyone running more than a handful of database-backed services who wants one place to tune, monitor and — above all — **back up**, instead of N scattered database containers.



<p align="center">
  <img src="../../../assets/logos/postgresql.svg" width="180">
</p>

<br>



## Official container image

- Image: [`postgres`](https://hub.docker.com/_/postgres) (Docker Official Image, Debian-based)
- Project: [postgresql.org](https://www.postgresql.org/)
- Default pin here: **18** (latest minor 18.7). PostgreSQL **19** is GA (2026-11-19) but a fresh `.0` — this package deliberately stays on the settled major for a database that holds real data. 18/17/16 are all still supported.

## Deployment Notes

- **One container, shared on purpose.** The server joins an external Docker network called `database`; each app stack joins the same network and connects to host `postgres` on port `5432`. No port is published to the LAN. Create the network once: `docker network create database`.
- **Sidecar vs shared — the trade-off.** A per-app sidecar is simpler and fully isolated (one app can't touch another's DB), but you end up tuning and backing up nothing consistently. A shared server centralises backups/tuning/monitoring at the cost of a blast-radius you manage with **separate roles + databases + least privilege** (see below). For a growing homelab the shared model usually wins; keep secrets-heavy apps (Vaultwarden, Vault) on their own.
- **`PGDATA` subdirectory.** Data lives in `/var/lib/postgresql/data/pgdata` (a subdir of the named volume `pgdata`) so mount artefacts never end up inside the data directory.
- **Integrity + modern auth at initdb.** `POSTGRES_INITDB_ARGS=--data-checksums` turns on page checksums (early corruption detection); `--auth-host=scram-sha-256` + `POSTGRES_HOST_AUTH_METHOD=scram-sha-256` force modern password hashing, not legacy md5. **These apply only on first init** — changing them later needs a dump/restore.
- **Tuning** is passed as `-c` flags in `command` (externalised to `.env`). The defaults suit ~1-2 GB of container RAM; regenerate a set for your host at [pgtune](https://pgtune.leopard.in.ua/) and keep `shared_buffers` ~25% / `effective_cache_size` ~50-75% of the memory you give the container.
- **Healthcheck** uses `pg_isready` against the bootstrap user/db (the `$$` escapes the compose variable so it expands inside the container, not at parse time).
- **Secrets.** `POSTGRES_PASSWORD` is required (`:?` fails the deploy if unset). Generate it with `openssl rand -base64 24`. Don't commit it — better, encrypt it with **SOPS + age** (see `hardening/37`, which pairs with this day) or mount it via Docker secrets (`hardening/14`).
- **Hardening.** Level-1 (`no-new-privileges`, mem/cpu/pids limits) is always on. A commented Level-2 `cap_drop:[ALL]` + selective give-backs is included — test it against an **empty** volume, since initdb is the fussy part. `read_only` is intentionally not used (Postgres writes throughout its data dir; the named volume holds those writes).

## Give each app its own role + database (least privilege)

Don't hand apps the superuser. For each app:

```sql
CREATE ROLE immich WITH LOGIN PASSWORD 'xxxx';
CREATE DATABASE immich OWNER immich;
REVOKE ALL ON DATABASE immich FROM PUBLIC;
```

Then point the app at `postgresql://immich:xxxx@postgres:5432/immich`. You can also drop `.sql` files into `./initdb.d` (mounted to `/docker-entrypoint-initdb.d`) to create these automatically on first init.

## Backups (the whole point of centralising)

```bash
# Single database:
docker exec postgres pg_dump -U postgres -d immich -Fc > immich.dump
# Everything incl. roles/globals:
docker exec postgres pg_dumpall -U postgres > all.sql
```

Wire `pg_dumpall` (or per-db `pg_dump -Fc`) into your existing backup script, and back up the `pgdata` volume as well. Restore a custom-format dump with `pg_restore`.

## Example Use

- A single DB backing Immich + Paperless + Nextcloud + Authentik, each with its own role/database.
- A remote-state or app backend that needs a real relational store (not SQLite).
- A place to practise roles, `psql`, `EXPLAIN`, extensions (`pgvector`, `postgis`) in one spot.

## Thanks

To the [PostgreSQL Global Development Group](https://www.postgresql.org/) and the maintainers of the [official Docker image](https://github.com/docker-library/postgres).

## Links

- Official image docs: https://hub.docker.com/_/postgres
- Versioning / support policy: https://www.postgresql.org/support/versioning/
- pgtune: https://pgtune.leopard.in.ua/
