# Docker Compose Services


<p align="center">
  <img src="../assets/mascot/termkujira.png" width="180">
</p>

<br>


This directory collects the self-hosted services running in the homelab. Each
service is a self-contained Docker Compose stack — its own `docker-compose` file,
an example env and a README — and the stacks are grouped by purpose into the
categories below. The collection grows over time; the current list of services
in each category lives in that category's README.

Nothing here contains real credentials — every stack ships an example env you
copy and fill in.

<table>
  <tr>
    <td width="80" align="center"><a href="media/"><img src="../assets/icons/clapperboard.svg" width="64" alt="Media"></a></td>
    <td><a href="media/"><b>Media</b></a><br>Streaming and libraries for video, audiobooks, comics and photos.</td>
  </tr>
  <tr>
    <td width="80" align="center"><a href="apps/"><img src="../assets/icons/app-window.svg" width="64" alt="Apps"></a></td>
    <td><a href="apps/"><b>Apps</b></a><br>Personal and productivity applications — finance, documents, notes, tasks, passwords.</td>
  </tr>
  <tr>
    <td width="80" align="center"><a href="infra/"><img src="../assets/icons/server.svg" width="64" alt="Infrastructure"></a></td>
    <td><a href="infra/"><b>Infrastructure</b></a><br>The plumbing — reverse proxy, dashboard, stack manager and Git hosting.</td>
  </tr>
  <tr>
    <td width="80" align="center"><a href="observability/"><img src="../assets/icons/activity.svg" width="64" alt="Observability"></a></td>
    <td><a href="observability/"><b>Observability</b></a><br>Metrics, logs, uptime and live system health.</td>
  </tr>
  <tr>
    <td width="80" align="center"><a href="databases/"><img src="../assets/icons/database-zap.svg" width="64" alt="Databases"></a></td>
    <td><a href="databases/"><b>Databases</b></a><br>Shared and standalone data backends.</td>
  </tr>
</table>

## Layout

```
docker_compose_services/
├── media/           video, audiobooks, comics, photos
├── apps/            personal & productivity apps
├── infra/           proxy, dashboard, stack manager, git
├── observability/   metrics, logs, uptime
└── databases/       data backends
```

Each service folder keeps its own `docker-compose` file, example env and README,
so it can be understood — and run — on its own. New services are added into the
category they belong to, and listed in that category's README.

---

## Requirements

Every stack here needs **Docker Engine** and the **Docker Compose v2** plugin
(`docker compose`, with a space). The run commands are identical on any Linux
distro — only the install step differs.

Quickest cross-distro install (detects your distro):

```bash
curl -fsSL https://get.docker.com | sh
```

Or install from your distro's packages:

| Distro | Install |
|--------|---------|
| Debian / Ubuntu | Docker's apt repo → `apt install docker-ce docker-ce-cli containerd.io docker-compose-plugin` |
| Fedora / RHEL | Docker's dnf repo → `dnf install docker-ce docker-ce-cli containerd.io docker-compose-plugin` |
| Arch | `pacman -S docker docker-compose` |


Prefer Docker's official repo so you get Compose **v2**. Some older setups — e.g.
Debian 12 with the distro's own `docker-compose` package — only ship the legacy
**v1** standalone, where the command is `docker-compose` (with a hyphen). It is
otherwise identical: just swap `docker compose` → `docker-compose` in the steps.

---

## Services

### [Apps](apps/)
- [Firefly III](apps/firefly/) — personal finance manager (accounts, budgets, reports)
- [Paperless-ngx](apps/paperless-ngx/) — document management with OCR & full-text search
- [Portainer](apps/portainer/) — web UI for managing Docker
- [SillyTavern](apps/sillytavern/) — front-end for chatting with LLMs / AI characters
- [Stirling-PDF](apps/stirling-pdf/) — web toolkit for PDF operations (merge, split, OCR, convert)
- [Trilium](apps/trilium/) — hierarchical note-taking / knowledge base
- [Vaultwarden](apps/vaultwarden/) — password manager server (Bitwarden-compatible)
- [Wekan](apps/wekan/) — kanban board (Trello alternative)
- [Linkwarden](apps/linkwarden/) — bookmark manager that archives pages (screenshot, PDF, full text) and searches them
- [Mealie](apps/mealie/) — recipe manager & meal planner (imports recipes from a URL)
- [IT-Tools](apps/it-tools/) — ~100 handy developer/IT utilities in the browser
- [ntfy](infra/ntfy/) — push notifications to your phone from scripts & servers
- [Syncthing](apps/syncthing/) — continuous peer-to-peer file synchronization
- [Nextcloud](apps/nextcloud/) — files, calendar & contacts suite (self-hosted cloud)
- [FreshRSS](apps/freshrss/) — self-hosted RSS / Atom feed aggregator
- [Vikunja](apps/vikunja/) — self-hosted to-do & task management (lists, kanban, calendar)
- [Memos](apps/memos/) — lightweight self-hosted notes / microblog (Markdown)
- [Home Assistant](apps/home-assistant/) — local-first home automation hub
- [BookStack](apps/bookstack/) — self-hosted wiki / documentation platform
- [code-server](apps/code-server/) — VS Code in the browser (self-hosted)
- [Filebrowser](apps/filebrowser/) — web-based file managery
- [Grocy](apps/grocy/) — self-hosted groceries & household ERP (stock, best-before, chores)
- [PairDrop](apps/pairdrop/) — local, browser-based P2P file sharing (open AirDrop)
- [Mattermost](apps/mattermost/) — self-hosted team chat (Slack/Discord alternative)
- [Changedetection.io](apps/changedetection/) — watch web pages and get notified when they change
- [Excalidraw](apps/excalidraw/) — hand-drawn-style virtual whiteboard (self-hosted frontend)
- [NocoDB](apps/nocodb/) — open-source Airtable alternative (smart spreadsheet over a database)
- [Ghost](apps/ghost/) — modern publishing platform (blog, newsletter, memberships)
- [Metabase](apps/metabase/) — open-source business intelligence & dashboards over your databases
- [Snipe-IT](apps/snipe-it/) — free, open-source IT asset management
- [PrivateBin](apps/privatebin/) — minimalist, zero-knowledge encrypted pastebin
- [Backrest](apps/backrest/) — web UI for restic: scheduled, encrypted, restorable backups (works with Garage/S3)
- [Grist](apps/grist/) — spreadsheet-database hybrid: typed columns, relations, Python formulas
- [Outline](apps/outline/) — team wiki / knowledge base (SSO-only)
- [Bitwarden](apps/bitwarden/) — official self-hosted server ("lite"), the .NET counterpart to Vaultwarden
- [Karakeep](apps/karakeep/) — AI bookmark manager (crawl, snapshot, full-text search, auto-tag) — ex-Hoarder

### [Media](media/)
- [Audiobookshelf](media/audiobookshelf/) — audiobook & podcast server
- [Immich](media/immich/) — photo & video backup with ML search (Google Photos alternative)
- [Jellyfin](media/jellyfin/) — media server for movies, shows & music
- [Kavita](media/kavita/) — reader/server for ebooks, comics & manga
- [Komga](media/komga/) — comics, manga & digital book library server
- [Navidrome](media/navidrome/) — music server (Subsonic-compatible) with offline apps
- [Jellyseerr](media/jellyseerr/) — media request & discovery front end for Jellyfin
- [Prowlarr](media/prowlarr/) — indexer manager/proxy for the *arr stack
- [Sonarr](media/sonarr/) — TV series collection manager for the *arr stack
- [qBittorrent (VPN-routed)](media/qbittorrent-vpn/) — torrent client routed through a VPN (gluetun) with kill-switch
- [Radarr](media/radarr/) — movie collection manager for the *arr stack
- [Calibre-Web](media/calibre-web/) — web front-end for an existing Calibre e-book library
- [Bazarr](media/bazarr/) — automatic subtitle download & sync for the *arr stack
- [Lidarr](media/lidarr/) — music collection manager for the *arr stack (finds, downloads, tags & organises albums)

### [Infra](infra/)
- [Dockge](infra/dockge/) — web manager for Docker Compose stacks
- [Gitea](infra/gitea/) — self-hosted Git service (repos, issues, CI)
- [Homepage](infra/homepage/) — dashboard / start page for all services
- [Nginx](infra/nginx/) — reverse proxy / web server
- [Transmission VPN hub](infra/transmission-vpn-hub/) — VPN gateway (gluetun) + Transmission; route any service through the VPN
- [Nginx Proxy Manager](infra/nginx-proxy-manager/) — reverse proxy UI with automatic Let's Encrypt HTTPS
- [n8n](infra/n8n/) — workflow automation (visual, self-hosted)
- [AdGuard Home](infra/adguardhome/) — network-wide DNS ad & tracker blocker
- [Watchtower](infra/watchtower/) — automatically update running containers
- [authentik](infra/authentik/) — self-hosted SSO / identity provider (OAuth2, SAML, LDAP, proxy auth)
- [SearXNG](infra/searxng/) — private, self-hosted metasearch engine
- [Woodpecker CI](infra/woodpecker/) — lightweight, forge-native CI/CD (pairs with Gitea)
- [Docker Registry + UI](infra/docker-registry/) — private container registry with a web UI
- [Stalwart Mail](infra/stalwart/) — modern all-in-one mail server (SMTP/IMAP/JMAP)
- [Infisical](infra/infisical/) — self-hosted secrets management for apps & infrastructure
- [Garage](infra/garage/) — lightweight self-hosted S3-compatible object storage (backups, CI artifacts, Terraform state)
- [wg-easy](infra/wg-easy/) — self-hosted WireGuard VPN server with a web UI
- [Diun](infra/diun/) — Docker Image Update Notifier: pings you (ntfy) when your images have updates
- [Traefik](infra/traefik/) — cloud-native reverse proxy; auto-discovers Docker services, automatic Let's Encrypt TLS
- [Caddy](infra/caddy/) — reverse proxy & web server with zero-config automatic HTTPS and HTTP/3
- [Keycloak](infra/keycloak/) — identity & access management (OIDC/OAuth2/SAML) for single sign-on
- [Pocket ID](infra/pocket-id/) — minimal passkey-only OIDC provider for single sign-on
- [Headscale](infra/headscale/) — self-hosted Tailscale control server for a private WireGuard mesh
- [Pangolin](infra/pangolin/) — tunneled reverse proxy; expose home services via a VPS with no inbound ports
- [Vault](infra/vault/) — secrets manager (Raft storage, starts sealed)
- [Harbor](infra/harbor/) — enterprise container registry (UI, RBAC, Trivy scanning, signing, replication)

### [Observability](observability/)
- [Glances](observability/glances/) — live system resource monitor
- [Monitoring](observability/monitoring/) — Prometheus + Grafana + Loki metrics & logs stack
- [Uptime Kuma](observability/uptime_kuma/) — uptime monitoring & status pages
- [Dozzle](observability/dozzle/) — real-time Docker log viewer in the browser
- [Scrutiny](observability/scrutiny/) — S.M.A.R.T. disk health monitoring dashboard
- [Umami](observability/umami/) — privacy-friendly, self-hosted web analytics
- [Speedtest Tracker](observability/speedtest-tracker/) — scheduled internet speed tests with a history dashboard
- [Healthchecks](observability/healthchecks/) — cron & backup monitoring (dead-man's switch): alerts when a job stops checking in
- [Gatus](observability/gatus/) — health dashboard & status page (uptime + alerting)
- [Jaeger](observability/jaeger/) — distributed tracing backend (OpenTelemetry/OTLP, the traces pillar)

### [Databases](databases/)
- [MySQL](databases/mysql/) — MySQL/MariaDB instance for development & learning
- [MySQL (prod)](databases/mysql_prod/) — production MySQL/MariaDB instance
- [Nginx + MySQL + Redis](databases/nginx_mysql_redis/) — bundled backend stack (proxy + database + cache)
- [PostgreSQL](databases/postgresql/) — standalone shared database server (tuned, SCRAM auth, data checksums, one DB for many apps)
