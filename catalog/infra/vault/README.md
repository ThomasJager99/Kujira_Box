# HashiCorp Vault

**Vault** is a secrets manager: a single, audited, access-controlled home for
the sensitive values that would otherwise be scattered across `.env` files,
compose files, and shell history — API keys, database passwords, TLS private
keys, SSH CA keys, cloud credentials. Instead of baking secrets into images or
committing them by accident, applications *ask Vault* for them at runtime, over
an authenticated API, with every request logged. Vault can also **generate**
short-lived secrets on demand (dynamic database credentials that expire),
encrypt data as a service (transit engine), and act as a private PKI/certificate
authority.

In this hardening-flavoured catalog Vault is the logical top of the secrets
ladder from hardening **#14**: plaintext `.env` → Docker secrets → SOPS+age →
**a real secrets manager**. It's the "step 4" that entry pointed at.

> **Licensing note.** HashiCorp Vault is distributed under the BSL (Business
> Source License), not a classic OSI open-source license. If you specifically
> want an MPL-licensed, community-governed drop-in, **OpenBao** is the fork —
> same config, same CLI, same API. This package targets Vault; set
> `VAULT_IMAGE=openbao/openbao` to run OpenBao instead.


<p align="center">
  <img src="../../../assets/logos/hashicorp-vault.svg" width="180">
</p>

<br>



## Official container image

- Docker Hub: <https://hub.docker.com/r/hashicorp/vault>
- Project: <https://developer.hashicorp.com/vault>

## Deployment Notes

- **One container** (`hashicorp/vault`) running in **`server` mode** with
  **integrated Raft storage** — no external database; encrypted data lives in
  the `vault_data` volume. (Never use the image's *dev* mode for real data: it's
  in-memory, auto-unsealed, and dumps a root token to the logs.)
- **It starts SEALED.** This is by design and the single most important thing to
  understand — see *First-run* below. Until you unseal it, Vault can't decrypt
  anything, including its own data.
- **`IPC_LOCK` capability** is granted deliberately so Vault can `mlock()` its
  memory and keep secrets from being swapped to disk. This is the one privilege
  it genuinely needs — a textbook "add back exactly one capability" case for
  hardening #03.
- **Config as code:** `config/vault.hcl` is mounted **read-only**. Raft storage,
  the listener, and cluster addresses are defined there.
- **TLS:** the example disables TLS *on Vault's own listener* on the assumption
  it sits behind a TLS-terminating reverse proxy and is bound to `127.0.0.1`.
  That's why `LISTEN_ADDR` defaults to `127.0.0.1` here (unlike most services) —
  a plaintext Vault must never be reachable on the open LAN. Expose it directly
  only with real certs.
- **Ports:** `8200` (API + web UI) published; `8201` (cluster) stays internal.
- **Healthcheck** hits `/v1/sys/health` with query params so that *sealed* and
  *uninitialized* still count as healthy — otherwise a freshly restarted Vault
  (sealed until you unseal it) would show unhealthy forever.
- **Limits & listen address externalised to `.env`**, plus the pinned image tag.

## First-run: initialize and unseal

Vault comes up sealed and empty. Exactly once, initialize it:

```bash
docker compose up -d
docker compose exec vault vault operator init
```

This prints **5 unseal key shares** and an **initial root token**. Store them
somewhere safe and offline — losing the unseal keys means losing all data; this
is the one set of secrets that cannot live *in* Vault.

Then unseal (default needs **3 of the 5** keys; run three times with three
different keys):

```bash
docker compose exec vault vault operator unseal   # paste key 1
docker compose exec vault vault operator unseal   # paste key 2
docker compose exec vault vault operator unseal   # paste key 3
docker compose exec vault vault status            # Sealed: false
```

Log in with the root token to configure auth methods and secrets engines — then
create a non-root admin and **stop using the root token for daily work**.

> Vault re-seals every time the container restarts. For unattended homelab use
> you can later configure **auto-unseal** (e.g. via the transit engine of a
> second Vault, or a cloud KMS) — but manual unseal is the right place to start
> and to understand the model.

## Example Use

- A **central secret store** for your stack — apps read DB passwords and API
  keys from Vault instead of from committed `.env` files.
- **Dynamic database credentials** — Vault issues a unique, short-lived
  Postgres/MySQL login per app and revokes it automatically.
- **Encryption as a service** (transit engine) — encrypt/decrypt data without
  your app ever handling the key.
- **Private PKI** — Vault as an internal certificate authority issuing
  short-lived TLS certs to your services.

## Hardening

- **Level 1 (always on):** `no-new-privileges`, pinned image, memory/CPU/PID
  limits, and the single deliberate `IPC_LOCK` cap_add.
- **Level 2/3 (commented):** `cap_drop: [ALL]` (leaving only IPC_LOCK) and
  `read_only: true` are strong fits — Vault writes only to its two volumes — but
  test before enabling. See #03 (capabilities), #04 (read-only rootfs).
- **Access posture:** bound to `127.0.0.1` behind a reverse proxy by default
  (#07/#09). Don't publish Vault to the LAN in plaintext.

## Thanks

To HashiCorp for Vault, and to the **OpenBao** community for keeping an
open-source fork alive.

## Links

- Docs: <https://developer.hashicorp.com/vault/docs>
- Config reference: <https://developer.hashicorp.com/vault/docs/configuration>
- OpenBao (OSS fork): <https://openbao.org>
- Image: <https://hub.docker.com/r/hashicorp/vault>
