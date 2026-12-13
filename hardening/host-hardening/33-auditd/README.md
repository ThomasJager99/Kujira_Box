# 33 · auditd — the host's tamper-evident audit trail

Everything so far in **host-hardening/** has been about *prevention* — a smaller
SSH surface (#30), a real firewall (#31), tightened kernel knobs (#32). This
entry is *detection* on the host: a record of **who did what**. If an attacker
(or you, at 2 a.m.) touches `/etc/shadow`, loads a kernel module, runs `docker`,
or edits the sudoers file, **auditd** writes it down — with the user, the
process, the timestamp and the syscall.

It's the host-level twin of **Falco** (runtime-security/27): Falco watches the
*container* syscall stream via eBPF; auditd is the Linux kernel's own **audit
subsystem**, watching the *whole host*. On a Docker box that matters a lot —
root on the host owns the daemon, which owns every container — so the host needs
its own forensic log, independent of Docker.

## What's the risk

- **No trail = no forensics.** After an incident, "what changed and when?" is
  unanswerable if nothing recorded it. Shell history lies (it can be cleared or
  disabled); app logs don't see `chmod 4755 /bin/bash`.
- **Sensitive files change silently.** `/etc/passwd`, `/etc/sudoers`,
  `/etc/ssh/sshd_config`, `/root/.ssh/authorized_keys` — a change here is a
  classic persistence/escalation move and should never pass unseen.
- **The Docker surface is privileged.** The daemon binary, `/etc/docker`,
  `/var/lib/docker`, `containerd`, `runc` — anyone able to touch these controls
  your containers. The **CIS Docker Benchmark** explicitly recommends auditing
  all of them (it's section 1 of the benchmark that #34 docker-bench grades).

## How it's done

auditd is a host package — not a container. (Running it in a container is the
wrong tool; it audits the kernel of whatever host it's on.)

```bash
# Debian/Ubuntu
sudo apt install auditd audispd-plugins
sudo systemctl enable --now auditd
```

**The pieces:**

| Thing | Role |
|---|---|
| `auditd` | the daemon; writes events to `/var/log/audit/audit.log` |
| `/etc/audit/auditd.conf` | daemon config (log size, rotation, disk-full behaviour) |
| `/etc/audit/rules.d/*.rules` | your persistent rules (compiled at boot) |
| `augenrules --load` | compile `rules.d/` → load into the kernel |
| `auditctl` | load/inspect rules live (`-l` list, `-s` status) |
| `ausearch` / `aureport` | query and summarise the log |

**Two kinds of rules** (see `audit.rules` in this folder for a full example):

```bash
# 1. WATCH a file/dir: -p = permissions (w=write, a=attribute, r=read, x=exec)
#    -k = a key you grep on later. Watching reads (r) is powerful but noisy.
-w /etc/shadow        -p wa -k identity
-w /etc/sudoers       -p wa -k scope
-w /etc/ssh/sshd_config -p wa -k sshd

# 2. SYSCALL rule: fire on a syscall, filtered by arch/uid/etc.
#    (execve = every command run; great signal, high volume — key it well.)
-a always,exit -F arch=b64 -S execve -F euid=0 -k rootcmd

# Docker / container surface (CIS Docker §1)
-w /usr/bin/dockerd   -p wa -k docker
-w /var/lib/docker    -p wa -k docker
-w /etc/docker        -p wa -k docker
-w /usr/bin/containerd -p wa -k docker
-w /usr/bin/runc      -p wa -k docker
```

**Make the ruleset tamper-resistant.** The last line `-e 2` sets *immutable*
mode — rules can't be changed until the next reboot, so an attacker who gets
root can't quietly `auditctl -D` your rules without a reboot (which is itself
noisy). Trade-off: **you** also must reboot to change rules. Use `-e 1` (enabled,
mutable) while you're still tuning, `-e 2` once settled.

**Keep it from eating the disk.** In `auditd.conf`:

```
max_log_file = 50              # MB per log file
num_logs = 5                   # rotate, keep 5
max_log_file_action = ROTATE
space_left_action = SYSLOG     # warn when low
admin_space_left_action = SINGLE   # or HALT — decide how paranoid
```

`-f 1` (failure → printk, the sane default) vs `-f 2` (failure → kernel panic;
for high-compliance only — a full audit buffer will take the box down).

## How to verify

```bash
sudo auditctl -s          # status: enabled, backlog, lost events (lost>0 = raise -b)
sudo auditctl -l          # list the rules actually loaded in the kernel

# Trigger one and find it:
sudo touch /etc/shadow
sudo ausearch -k identity -i | tail        # -i = interpret uids/syscalls to names

sudo aureport --auth        # summary report, e.g. authentication events
```

If `ausearch -k identity` shows your `touch` with the right `auid` (the *login*
user, which survives `sudo`/`su` — the key forensic field), it's working.

## Where this sits in the series

- Detection layer on the **host**, complementing Falco (#27) in **containers**.
- Feeds the graders next: **#34 CIS docker-bench** checks exactly these Docker
  audit rules exist; **#35 Lynis** scores whether auditd is installed and armed.
- Prevention (#30–#32) + detection (#33) together = you shrank the surface
  *and* you'd know if someone probed what's left.

## Links

- auditd man pages: `man auditctl`, `man audit.rules`, `man ausearch`
- Linux Audit documentation: <https://github.com/linux-audit/audit-documentation/wiki>
- CIS Docker Benchmark (section 1 = host audit rules): <https://www.cisecurity.org/benchmark/docker>
