# 38 · Capstone — a hardened reference stack

This is the finale. Entries `01`–`37` each took one control in isolation; a real deployment has to apply them **together**, and knowing *which* to apply *where* is the actual skill. This capstone does two things:

1. States the **Level 1 / 2 / 3 policy** — the rule for how much hardening a given container gets.
2. Ships one **fully-hardened reference stack** (`hardened-stack.example.yml`) — a typical web app + PostgreSQL + Redis behind a reverse proxy — with every applicable control turned on and a comment on each line pointing back to the entry that explains it.

Read it as the answer to "I've learned 37 things — now what does a *finished* stack actually look like?"

## The Level 1 / 2 / 3 policy

Not every container should be hardened to the same depth. Over-hardening a fragile image just breaks it and teaches you to disable security wholesale (the `security_opt: unconfined` anti-pattern from `28`/`29`). Grade the effort:

### Level 1 — ALWAYS ON (every container, no exceptions)
Cheap, universally safe, no reason to skip:
- `no-new-privileges:true` — no setuid privilege escalation (`03`)
- `mem_limit` + `mem_reservation` + `cpus` + `pids_limit` — availability is a security property; stops a fork-bomb / leak taking the host down (`05`)
- **Pinned image** — a real tag, ideally `@sha256` digest (`20`), from a trusted source (`15`)
- `restart: unless-stopped`
- Secrets via `${VAR:?}` from an encrypted source, never baked in (`14`, `37`)
- Don't publish a port you don't need; bind the ones you do to `127.0.0.1` behind the proxy (`07`, `09`)

### Level 2 — PER-IMAGE (apply when the image tolerates it; test first)
- `cap_drop: [ALL]` + add back only what it needs (`03`) — most web apps need **none**; things binding :80/:443 need `NET_BIND_SERVICE`; images that chown at startup need `CHOWN DAC_OVERRIDE FOWNER SETUID SETGID`
- Network segmentation: a `backend` network with `internal: true` for anything that never needs egress — databases, caches, search (`06`)
- A tightened `seccomp` (`28`) / `apparmor` (`29`) profile where you've built one
- Run as a non-root `user:` where the image supports it (`02`)

### Level 3 — COMMENTED, OPT-IN (strongest; needs deliberate testing or special hardware)
- `read_only: true` + `tmpfs` for scratch paths — clean for stateless apps, breaks stateful/LSIO ones (`04`)
- `docker-socket-proxy` instead of a raw socket mount for anything that reads the Docker API (`08`)
- A micro-VM runtime (`runtime: runsc` gVisor `24`, or Kata `25`) for genuinely untrusted / socket-consuming workloads (`19`)

**The honest rule (from `P11` wg-easy): knowing a privilege is genuinely required is itself part of hardening.** Don't ship a fake-hardened, broken config. If something truly needs a capability or egress, give it that and shrink the blast radius elsewhere — segmentation, backups, monitoring.

## The reference stack

`hardened-stack.example.yml` is a working shape, not a specific app. It has:

| Service | Role | Hardening applied |
|---|---|---|
| `proxy` | reverse proxy + TLS, the only public face | L1 + L2 cap_drop (NET_BIND_SERVICE), only service with published ports (`07`/`09`) |
| `app` | the web application | L1 + L2 cap_drop:[ALL] + non-root + L3 read_only commented (`02`/`03`/`04`) |
| `db` | PostgreSQL | L1 + L2 cap give-backs + **backend internal:true** (`05`/`06`) |
| `cache` | Redis | L1 + L2 cap_drop + read_only (stateless-ish) + backend internal (`04`/`06`) |
| `socket-proxy` | filtered Docker API for a monitoring sidecar | the `08` pattern — raw socket never touches the app |

Each line is commented with its entry number so the file doubles as a map back into the series.

## Host side (the other half)

A hardened stack on a soft host is a house with a steel door and open windows. The capstone assumes the host work from the `host-hardening/` block is done:

- SSH key-only, no root login (`30`), ideally off the public internet entirely (behind WireGuard / Headscale)
- Real firewall understood and set, incl. the `DOCKER-USER` chain (`31`) and the UFW-bypass trap (`07`)
- Kernel sysctl hardened (`32`)
- `auditd` armed with Docker-aware rules (`33`)
- `unattended-upgrades` keeping it patched (`36`)
- Graded periodically: `docker-bench` for Docker (`34`), `Lynis` for the whole host (`35`)
- Runtime detection live: `Falco` watching the syscall stream → ntfy (`27`)

## How to verify (the series as a checklist)

Run `CHECKLIST.md` top to bottom against any stack before you call it done. The quick gut-checks:

```bash
# No container is quietly privileged or unconfined:
docker inspect $(docker ps -q) --format '{{.Name}} {{.HostConfig.Privileged}} {{.HostConfig.SecurityOpt}}'
# Caps actually dropped:
docker exec app grep Cap /proc/1/status      # CapEff all-zero = gold (03)
# The DB really has no egress:
docker exec db sh -c 'wget -qO- -T3 https://example.com' ; echo "exit=$?"   # should FAIL (06)
# Nothing unexpected is on the LAN:
sudo nmap -sT -p- <host-ip>                   # from another box (07)
# Secrets aren't in the image or env dump:
docker inspect app | grep -i -E 'password|secret|key'   # should show nothing sensitive (14)
```

## Where this leaves you

You now have: a policy for how hard to harden (L1/L2/L3), a reference stack that embodies it, a host baseline, and detection on top. That's a coherent, defensible self-hosting posture — and a portfolio artifact that shows you can reason about security, not just copy-paste compose. 🎓

**Series complete: 38 entries across container-isolation, network-and-access, supply-chain, sandboxing, runtime-security and host-hardening.**

## Links

- The whole series index: `../README.md`
- CIS Docker Benchmark: https://www.cisecurity.org/benchmark/docker
- Docker security docs: https://docs.docker.com/engine/security/
