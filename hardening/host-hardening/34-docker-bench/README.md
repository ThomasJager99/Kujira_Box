# 34 · CIS docker-bench — grade your Docker host against the benchmark

By now this series has built a lot of individual controls — drop-root, caps,
read-only, secrets, pinning, SSH, nftables, sysctl, auditd. **docker-bench** is
the report card: a single script that checks your host, daemon, images and
running containers against the **CIS Docker Benchmark** and prints PASS / WARN /
INFO for each item. It's how you find out which of the things you "meant to do"
are actually in place — and what you missed.

It's the automated counterpart to #33 auditd: auditd *records* host activity;
docker-bench *audits your configuration* at a point in time and tells you where
it's weak.

## What's the risk

- **Drift and blind spots.** Hardening done by hand across dozens of compose
  files always leaves gaps — an un-pinned image here, a container still running
  as root there, the docker daemon logging turned off, the audit rules you
  thought you added. You can't fix what you don't know is missing.
- **No shared yardstick.** "Is my Docker setup secure?" is unanswerable without
  a standard. The **CIS Docker Benchmark** is that standard — a published,
  versioned checklist the whole industry references. docker-bench runs it for
  you instead of checking ~100 items by hand.

## How it's done

docker-bench is a **one-shot tool, not a service** — you run it, read the
report, act on the WARNs, and run it again. Two ways:

**A) Run the official container** (needs broad host access to inspect it — see
`run-docker-bench.sh` in this folder):

```bash
docker run --rm --net host --pid host --userns host --cap-add audit_control \
  -e DOCKER_CONTENT_TRUST=$DOCKER_CONTENT_TRUST \
  -v /etc:/etc:ro \
  -v /usr/bin/containerd:/usr/bin/containerd:ro \
  -v /usr/bin/runc:/usr/bin/runc:ro \
  -v /usr/lib/systemd:/usr/lib/systemd:ro \
  -v /var/lib:/var/lib:ro \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  --label docker_bench_security \
  docker/docker-bench-security
```

**B) Clone and run the script** (easier to read what it checks / pin a version):

```bash
git clone https://github.com/docker/docker-bench-security.git
cd docker-bench-security
sudo sh docker-bench-security.sh            # or: -l report.log  -c check_section
```

> **Note on the project.** `docker/docker-bench-security` is the original and
> most-referenced, but it's slow-moving (last tagged release 1.6.1). The
> actively-maintained fork is **`aquasecurity/docker-bench`** — same idea, newer
> benchmark coverage. Either is fine; mention which you used. The CIS Docker
> Benchmark itself keeps advancing, so a check or two may lag the newest PDF.

## Reading the output — the sections

The report is grouped by CIS section:

| Section | What it checks | Ties to |
|---|---|---|
| **1 Host configuration** | separate `/var/lib/docker` partition, **auditd rules on the docker surface**, up-to-date engine | #33 auditd |
| **2 Docker daemon** | TLS, logging, `live-restore`, `no-new-privileges` default, userns-remap, disable legacy registry | #12 rootless, #14 |
| **3 Daemon config files** | ownership/permissions of `daemon.json`, `docker.sock`, certs | #08 socket |
| **4 Images / build** | non-root `USER`, trusted base, no secrets in layers, `HEALTHCHECK` | #02, #14, #15, #23 |
| **5 Container runtime** | cap_drop, no `--privileged`, read-only rootfs, pids/mem limits, no raw socket mount | #03, #04, #05, #08 |
| **6/7 Ops / swarm** | image sprawl, swarm config (skip if not using swarm) | — |

Section 1.1 explicitly wants audit rules on `dockerd`, `/var/lib/docker`,
`/etc/docker`, `containerd`, `runc`, … — i.e. it checks for exactly the rules
you added in **#33**. Section 5 is where all of Block A shows up per container.

## How to use it (not just run it)

1. Run it, redirect to a log: `sudo sh docker-bench-security.sh -l bench.log`.
2. Work the **[WARN]** lines — those are real gaps. **[INFO]** = judgement
   calls; **[NOTE]** = context.
3. Fix at the source (compose/daemon.json/audit rules), not with one-off tweaks.
4. Re-run until the WARNs are either gone or consciously accepted.
5. Keep it in mind as a periodic check (and, later, a CI gate).

Expect some WARNs you'll *accept* on a home-lab (e.g. no separate `/var/lib/docker`
partition, or a socket-mounting tool you understand like Dockge/Portainer) —
the goal is *knowing and deciding*, not a perfect score.

## Where this sits in the series

- **Auditor** of nearly everything built so far: Block A (per-container runtime,
  section 5), Block B (images, section 4), host (sections 1–3), and the #33
  audit rules (section 1.1).
- Pairs with **#35 Lynis** next — Lynis grades the whole *host* (not just
  Docker), a wider lens on the same "measure, then fix" idea.

## Links

- docker/docker-bench-security: <https://github.com/docker/docker-bench-security>
- aquasecurity/docker-bench (maintained fork): <https://github.com/aquasecurity/docker-bench>
- CIS Docker Benchmark: <https://www.cisecurity.org/benchmark/docker>
