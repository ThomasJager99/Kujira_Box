# Healthchecks

Healthchecks is a **cron job and background-task monitor** — a *dead-man's
switch*. Each job (a backup, a cron task, a scheduled script) pings a unique URL
when it finishes successfully. If a ping **doesn't** arrive on schedule,
Healthchecks alerts you. That's the key difference from Uptime Kuma: Kuma
actively pokes your services to see if they're up; Healthchecks passively waits
for your jobs to check in and **shouts about the silence** when they don't.

It's the right tool for "did last night's backup actually run?" — the question
that matters most precisely when the answer is no and nobody noticed.

App container + Postgres.


<p align="center">
  <img src="../../../assets/logos/healthchecks.svg" width="180">
</p>

<br>


## Official container image

[`healthchecks/healthchecks`](https://hub.docker.com/r/healthchecks/healthchecks)
— the project's own image. Pin a release tag (here `v5.0.3`).

## Deployment Notes

- **`SECRET_KEY` is required** — generate `openssl rand -hex 32`. Also set a
  strong `DB_PASSWORD`.
- **`SITE_ROOT` must be correct.** It's baked into the ping URLs handed to your
  jobs, so it has to match how you actually reach the site (your domain behind
  the proxy, or `http://host:8000`). Get it wrong and the copy-paste ping URLs
  point nowhere.
- **Create the admin user** after first start:
  ```bash
  docker compose run --rm web /opt/healthchecks/manage.py createsuperuser
  ```
- **Alerts without email.** Email (`EMAIL_*`) is optional. Healthchecks has many
  integrations you configure in the UI — **ntfy** (which you already run),
  webhooks, Telegram, Discord… so you can get alerts without running an SMTP
  setup.
- **No TLS in the image.** Put it behind your reverse proxy (hardening 09); the
  proxy must forward `X-Forwarded-For` and `X-Forwarded-Proto`.
- **DB is network-isolated** (`backend: internal: true`) — no egress.

## Example Use

```bash
cp docker-compose.example.yml docker-compose.yml
cp .env.example .env
# edit .env — SECRET_KEY, DB_PASSWORD, SITE_ROOT
docker compose up -d
docker compose run --rm web /opt/healthchecks/manage.py createsuperuser
# open http://<host>:8000 → create a Check → copy its ping URL
```

Then in a cron job / backup script, ping on success:
```bash
# at the end of your backup script:
curl -fsS -m 10 --retry 3 https://<your-healthchecks>/ping/<uuid> >/dev/null
```
If that line doesn't run (backup failed, box down), the ping is missing and you
get alerted. Pairs perfectly with **Backrest** — ping Healthchecks from a
post-backup hook.

## Thanks

Thanks to [Healthchecks](https://github.com/healthchecks/healthchecks) for a
clean, genuinely open cron monitor.

## Links

- Project: https://healthchecks.io/
- Source: https://github.com/healthchecks/healthchecks
- Self-hosted docs: https://healthchecks.io/docs/self_hosted_docker/
