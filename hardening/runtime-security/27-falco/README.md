# 27 · Falco — runtime threat detection (the alarm, not the lock)

**Category:** runtime-security

Everything up to here has been *prevention*: drop capabilities, read-only
rootfs, sandboxes, vetted images. Prevention fails sometimes. **Falco** is the
other half — **detection at runtime**. It is the CNCF container-security project
that watches the **actual system calls** your containers make, in real time, and
raises an alert the moment something behaves wrong: a shell spawning inside a
container, a read of `/etc/shadow`, an unexpected outbound connection, a write
to a binary directory, a container suddenly running as root.

Prevention is the lock on the door. Falco is the alarm that goes off when someone
is inside anyway.

---

## How it works

Falco loads a **driver** that taps the kernel's syscall stream:

- **modern eBPF** probe (preferred, no kernel module, needs a recent kernel), or
- the legacy kernel module / classic eBPF probe.

Every syscall from every container flows past a **rules engine**. Rules are
human-readable YAML conditions; Falco ships a solid default set and you add your
own. When a rule matches, Falco emits an event with the container, process,
user, and command — to stdout, a file, or out to **Falcosidekick**, which fans
it to ntfy / Slack / a webhook / Loki.

```yaml
# the shape of a rule (shipped example, lightly shown)
- rule: Terminal shell in container
  desc: A shell was spawned inside a container
  condition: container and proc.name in (bash, sh, zsh) and ...
  output: "Shell in container (user=%user.name container=%container.name cmd=%proc.cmdline)"
  priority: WARNING
```

---

## Run it (Docker host)

Falco needs to see the kernel + the host's process/container context, so it runs
with elevated access — this is one of the few legitimately privileged containers:

```yaml
services:
  falco:
    image: falcosecurity/falco:latest     # pin a real version in production
    privileged: true                       # or the narrower cap set from the docs
    restart: unless-stopped
    volumes:
      - /var/run/docker.sock:/host/var/run/docker.sock:ro
      - /proc:/host/proc:ro
      - /etc:/host/etc:ro
      - /dev:/host/dev
      # modern-eBPF needs kernel headers / BTF depending on the driver
    environment:
      - FALCO_DRIVER=modern_ebpf
```

Point its output at **ntfy** (which you already run) via Falcosidekick and you
get a phone alert the instant a container does something it never should.

---

## What to alert on first

- **A shell in a container that should never spawn one** (most web apps).
- **Reads of sensitive files** — `/etc/shadow`, SSH keys, cloud credentials.
- **Writes under `/usr/bin`, `/etc`, or a read-only area** — tampering.
- **Outbound connections from a service that should have no egress** (ties to
  network segmentation, entry 06 — Falco *catches* the thing the `internal`
  network was supposed to prevent).
- **A process escaping its expected profile** — unexpected `execve`, privilege
  changes, `setuid`.

Tune aggressively: an alarm that cries wolf gets ignored. Start with a few
high-signal rules, silence the noisy defaults for your workloads, grow from there.

---

## Where it sits in the chain

- It is the **detection** layer under everything: caps/seccomp/sandboxes reduce
  what *can* happen; Falco tells you when something *did*.
- **28 (seccomp)** blocks syscalls; Falco *observes* them — the same syscall
  surface, one preventing, one watching. Run both.
- **06 (segmentation) / 08 (socket)** — Falco is how you find out those controls
  were bypassed or misconfigured, in production, while it's happening.
- Next in this category: custom **seccomp** and **AppArmor** profiles — turning
  "I saw it happen" into "it can't happen."

**Takeaway:** you will not prevent every intrusion, so you must be able to *see*
one. Falco watches the syscall stream and turns "a container is misbehaving" into
a real-time alert — the difference between finding out now and finding out from
the logs next week.
