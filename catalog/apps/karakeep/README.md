# Karakeep

**Karakeep** (formerly **Hoarder**) is a self-hosted "bookmark everything" app: save links, plain notes and images from a web UI, browser extension or mobile app, and Karakeep does the heavy lifting — it **crawls each page** with a headless Chrome (grabbing full text plus a cached snapshot so the content survives even if the original goes offline), **indexes everything in Meilisearch** for instant full-text search, and optionally **auto-tags with an LLM** (OpenAI, or a local Ollama — no cloud required). It benefits anyone drowning in browser bookmarks who wants a searchable, self-owned, AI-organised archive instead of a dead folder tree. It's the AI-era successor to the plain bookmark managers in this catalogue (Linkwarden).


<p align="center">
  <img src="../../../assets/logos/karakeep-dark.svg" width="180">
</p>

<br>



## Official container images

- App: [`ghcr.io/karakeep-app/karakeep`](https://github.com/karakeep-app/karakeep) — latest stable **0.36.0** (2026-12-06)
- Crawler: `ghcr.io/karakeep-app/karakeep-chrome` (project's own headless-Chrome image)
- Search: [`getmeili/meilisearch`](https://hub.docker.com/r/getmeili/meilisearch) `v1.55.0` (the version upstream's compose pins)

## Deployment Notes

- **Three containers, verified against upstream's `docker/docker-compose.yml`:**
  - `web` — the Next.js app + worker. Talks to the other two by service name (`http://meilisearch:7700`, `http://chrome:9222`). The **only** container with a published port (`3000`).
  - `chrome` — headless Chrome that fetches the pages you bookmark. No published port; `init: true` reaps zombie Chrome processes; `--disable-dev-shm-usage` keeps `/dev/shm` modest.
  - `meilisearch` — the search index. No published port, backend-only.
- **Network split (hardening/06):** `web` and `chrome` sit on `frontend` because both need **egress** (crawling the web / reaching the AI provider). `meilisearch` sits only on `backend` (`internal: true`) — the search index never needs the internet.
- **`DATA_DIR=/data` is fixed** inside the image — don't change it. The `karakeep_data` volume (snapshots, assets, SQLite app DB) and `karakeep_meili` (the index) are your backup targets.
- **Required secrets:** `NEXTAUTH_SECRET` and `MEILI_MASTER_KEY` (generate each with `openssl rand -base64 36`), and `NEXTAUTH_URL` set to the **exact** public URL you'll use — a mismatch breaks login. The compose uses `${VAR:?}` so the deploy fails fast if any is unset. Encrypt them with **SOPS+age** (`hardening/37`) rather than committing plaintext.
- **Lock signups:** create your account on first run, then set `DISABLE_SIGNUPS=true` and redeploy.
- **AI is optional.** With no `OPENAI_API_KEY` / `OLLAMA_BASE_URL`, Karakeep works fully as a crawling + search archive; the LLM only adds automatic tags/summaries. For a no-cloud setup, point `OLLAMA_BASE_URL` at an Ollama on the host (`http://host.docker.internal:11434`).
- **Healthcheck:** `web` uses busybox `wget` against its own root. `chrome` and `meilisearch` images ship no HTTP client, so `web` uses `depends_on: service_started` for them (consistent with the Linkwarden build in this catalogue).
- **Reverse proxy:** bind `LISTEN_ADDR=127.0.0.1` and front it with your proxy + TLS (`hardening/09`).

## Example Use

- A searchable personal archive of articles, docs and references that won't rot when links die (cached snapshots).
- Clip recipes/products/research from the browser extension; let the LLM tag them automatically.
- A self-owned Pocket / Raindrop replacement with real full-text search.

## Thanks

To the [Karakeep team](https://github.com/karakeep-app/karakeep) (ex-Hoarder) and to [Meilisearch](https://www.meilisearch.com/).

## Links

- Project: https://github.com/karakeep-app/karakeep
- Docs: https://docs.karakeep.app/
- Meilisearch image: https://hub.docker.com/r/getmeili/meilisearch
