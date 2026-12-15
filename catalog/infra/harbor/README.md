# Harbor

**Harbor** is a CNCF-graduated, self-hosted **container registry** — but much
more than a place to `docker push`. On top of OCI image/artifact storage it adds
the things a bare registry (like the `docker-registry` already in this catalog)
doesn't: a web UI, **projects** with per-project RBAC and robot accounts,
**vulnerability scanning** of every pushed image via Trivy, **image signing**
and a content-trust policy, **replication** to/from other registries (Docker
Hub, GHCR, another Harbor), tag retention/immutability rules, quotas, and
webhooks. It's the "serious" registry you'd run in front of a real CI/CD
pipeline or a Kubernetes cluster.

In this portfolio it's the grown-up counterpart to `infra/docker-registry/`:
*same core job, enterprise feature set* — and it ties the whole supply-chain
hardening block together, because Harbor scans (Trivy, #16/#17), can enforce
"don't deploy unscanned/vulnerable images", and stores signatures (#21).



<p align="center">
  <img src="../../../assets/logos/harbor.svg" width="180">
</p>

<br>


## Official source

- Project: <https://goharbor.io/>
- Source + installers: <https://github.com/goharbor/harbor/releases>
- Images: `goharbor/*` on Docker Hub (pulled by the installer)

## How to install (authoritative path)

Harbor is **not** deployed from a hand-written compose. It ships an installer
that generates the real `docker-compose.yml` and all config/secret files from a
single config file, `harbor.yml`:

```bash
# 1. Download the installer for your version (online = pulls images on install,
#    offline = bundles them). Example, online installer for v2.16.0:
curl -LO https://github.com/goharbor/harbor/releases/download/v2.16.0/harbor-online-installer-v2.16.0.tgz
tar xzvf harbor-online-installer-v2.16.0.tgz
cd harbor

# 2. Edit harbor.yml (use the harbor.yml.example in THIS folder as your guide):
#    - hostname = real IP/DNS (not localhost)
#    - set harbor_admin_password and database.password
#    - set TLS cert paths under https: (or switch to external_url behind a proxy)
cp harbor.yml.tmpl harbor.yml && nano harbor.yml

# 3. Generate the compose + configs, then install (with the Trivy scanner):
sudo ./prepare
sudo ./install.sh --with-trivy
```

The **`harbor.yml.example`** in this folder is the file you edit (structure
matches v2.16.0). The **`docker-compose.example.yml`** here is a *readable
reference* of the ~9 containers the installer wires up — look at it to
understand the architecture, don't deploy it directly.

## Deployment Notes

- **~9 containers** behind one nginx proxy. Roles:
  - `proxy` (nginx-photon) — the only public entrypoint (80/443, TLS).
  - `core` — API, auth, projects, policies, scan orchestration.
  - `portal` — the Angular web UI.
  - `registry` (CNCF Distribution) — stores the actual image blobs.
  - `registryctl` — GC / quota / manifest operations.
  - `jobservice` — async jobs: replication, GC, webhooks, scans.
  - `postgresql` (harbor-db) — metadata.
  - `redis` — sessions, job queue, registry cache.
  - `trivy-adapter` — the CVE scanner (only with `--with-trivy`).
- **All state lives on the host `data_volume` (`/data`)** plus `/var/log/harbor`
  — those are your backup targets (DB, image blobs, config, secrets). Back up
  `/data` and the Harbor DB together.
- **TLS effectively required.** `docker push/pull` refuses plain HTTP unless each
  client adds your host to `daemon.json` `insecure-registries`. Give Harbor a
  cert in `harbor.yml` (`https:` block), or terminate TLS at an external reverse
  proxy and set `external_url`.
- **`hostname` must be the real IP/DNS** clients use — not `localhost`. It's
  baked into image pull paths (`hostname/project/image:tag`).
- **Login & push:**
  `docker login registry.example.com` →
  `docker tag myimage registry.example.com/library/myimage:1.0` →
  `docker push registry.example.com/library/myimage:1.0`.
- **Footprint:** heaviest service in this catalog — budget **~4 GB RAM** and a
  few GB disk before images. Overkill for "just somewhere to push an image"
  (use `docker-registry` for that); worth it when you want scanning, RBAC and
  replication.
- **Upgrades are version-locked:** download the matching installer, read the
  release notes, back up first (`_version` in harbor.yml must not be hand-edited).

## Example Use

- A **private registry with teeth**: push your own CI-built images, auto-scan
  them for CVEs, and see the results per tag in the UI.
- **Pull-through / replication cache** of Docker Hub or GHCR so your cluster
  doesn't hammer (or get rate-limited by) upstream.
- The registry behind a **k3s/Kubernetes** lab — projects + robot accounts give
  clusters scoped pull credentials.
- Portfolio showpiece for **supply-chain security**: scanning + signing + a
  "block vulnerable images" policy, all self-hosted.

## Security / hardening

- **TLS on, strong admin + DB passwords** set in `harbor.yml` before first boot;
  change the admin password in the UI after install.
- **Turn on scanning and act on it** — enable "scan on push" and a project
  policy to prevent pulling images over a severity threshold (this is
  hardening/supply-chain #16/#17 enforced at the registry).
- **Projects + robot accounts, not the admin user**, for CI and clusters —
  least privilege per pipeline.
- **The `registry` container must never get the Docker socket** — it doesn't
  need it (hardening/network-and-access/08). Only `proxy` is public; keep the
  rest internal.
- **Back up `/data` + the DB encrypted**, off-box — it holds every image and all
  metadata.
- **Pin and verify.** Run the installer for a specific version; the generated
  compose pins `goharbor/*` images to that version (hardening/supply-chain/20).

## Thanks

To the **Harbor** maintainers and the CNCF, and to the Trivy (Aqua Security) and
CNCF Distribution projects Harbor builds on.

## Links

- Docs / install guide: <https://goharbor.io/docs/>
- Releases + installers: <https://github.com/goharbor/harbor/releases>
- Harbor vs a plain registry: <https://goharbor.io/docs/latest/>
