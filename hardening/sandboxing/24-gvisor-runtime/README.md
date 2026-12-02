# 24 · gVisor — a user-space kernel for your containers

**Category:** sandboxing

Entry 19 laid out the sandbox landscape: ordinary containers all share the
**host's single Linux kernel**, so one kernel-level exploit from inside a
container is a host compromise. This entry is the hands-on deep-dive on the
lightest of the real sandboxes — **gVisor** — and how to make Docker run a
container inside it with one line.

---

## The problem it solves

A normal container is just a process with namespaces and cgroups around it.
When that process makes a syscall — `open`, `socket`, `ioctl`, `keyctl` — it
talks **directly to the host kernel**. The Linux syscall surface is enormous
(~350 calls, many rarely audited), and most container escapes in the wild have
been kernel bugs reached through exactly those calls. `cap_drop`, `seccomp` and
read-only rootfs (entries 03–05) shrink that surface; they do not remove it.

**gVisor removes the direct path.** It is an application kernel, written in Go,
that runs in user space (the `runsc` runtime). Your container's syscalls hit
**gVisor**, not the host. gVisor reimplements the Linux syscall API itself and
only makes a small, tightly-filtered set of real syscalls to the host on the
container's behalf. A kernel exploit inside the container now attacks gVisor's
user-space kernel, not the host's — and even that is seccomp-boxed.

```
  normal:     container ──syscall──────────────► HOST KERNEL
  gVisor:     container ──syscall──► runsc (user-space kernel) ──tiny filtered set──► HOST KERNEL
```

---

## Install (Linux, Debian/Ubuntu)

gVisor ships its own apt repo. Official steps:

```bash
sudo apt-get install -y apt-transport-https ca-certificates gnupg
curl -fsSL https://gvisor.dev/archive.key | sudo gpg --dearmor \
  -o /usr/share/keyrings/gvisor-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/gvisor-archive-keyring.gpg] https://storage.googleapis.com/gvisor/releases release main" \
  | sudo tee /etc/apt/sources.list.d/gvisor.list > /dev/null
sudo apt-get update && sudo apt-get install -y runsc
```

Register it as a Docker runtime (it writes `/etc/docker/daemon.json` for you):

```bash
sudo runsc install
sudo systemctl reload docker
```

`/etc/docker/daemon.json` now contains:

```json
{
  "runtimes": {
    "runsc": { "path": "/usr/bin/runsc" }
  }
}
```

---

## Use it

One container, ad-hoc:

```bash
docker run --rm --runtime=runsc alpine dmesg | head
# the kernel it prints is gVisor's, not your host's
```

In Compose, per service:

```yaml
services:
  risky-thing:
    image: some/untrusted-tool:1.2.3
    runtime: runsc        # this container runs inside gVisor
    # everything else (cap_drop, read_only, limits) still applies on top
```

gVisor is **defence in depth, not a replacement** — keep `no-new-privileges`,
`cap_drop: ALL`, resource limits and read-only rootfs. They now protect a box
that is itself inside a sandbox.

---

## When to reach for it

- **Anything untrusted or internet-facing that executes code you don't control**
  — a scraper, a webhook runner, a user-submitted job, a CI step, a browser
  automation container.
- **The thing that must touch the Docker socket** (entry 08). Running the socket
  consumer under gVisor shrinks what a compromise of it can reach.
- Grist (the spreadsheet-DB service) already uses gVisor internally to sandbox
  user **formulas** — same idea, one level down.

## The trade-offs (be honest)

- **Performance.** Syscall-heavy and I/O-heavy workloads slow down (the user-space
  kernel is in the path). CPU-bound work is barely affected. Databases and
  high-throughput network services are the usual "not under gVisor" cases.
- **Compatibility.** gVisor implements *most* of Linux, not all. Exotic syscalls,
  some `/proc` and `/sys` corners, certain filesystems and direct hardware access
  may be unsupported. Test the specific image before you rely on it.
- **No hardware isolation.** gVisor is a software boundary. For a *hardware*
  boundary (a real guest kernel per container) you want Kata Containers — the
  next entry.

---

## Where it sits in the chain

- **19 (sandbox landscape)** — the map; this is the gVisor pin on it.
- **24 → 25 → 26** — the isolation ladder: gVisor (user-space kernel, cheap) →
  **Kata** (real microVM, stronger) → **Firecracker** (the microVM monitor under
  serverless). Climb it as the trust in the workload drops.
- **03/04/05/08** — gVisor sits *underneath* those controls, not instead of them.

**Takeaway:** a plain container trusts the host kernel completely. gVisor puts a
reimplemented kernel in user space between the two, so a container escape has to
beat a sandbox before it ever reaches your machine — at the cost of some
performance and some compatibility you must test for.
