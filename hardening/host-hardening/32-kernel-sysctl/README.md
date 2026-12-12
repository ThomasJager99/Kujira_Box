# 32 · Kernel hardening with sysctl

> Category: `host-hardening/`

The kernel has hundreds of tunable knobs exposed under `/proc/sys`, reachable
via the `sysctl` command. A handful of them are security-relevant: they control
how the network stack treats spoofed or redirected packets, whether the system
leaks kernel memory addresses to unprivileged users, and how hard it is to
exploit certain classes of bug. None of this replaces the container and firewall
work from earlier entries — it's the **host kernel's own posture**, the layer
beneath all of it. Most of these settings are cheap, safe, and set-and-forget.

## The risk

Default kernel settings favour compatibility and debuggability over security,
because the kernel ships for everything from a laptop to a router. On a server
that mostly means a few avoidable exposures:

- **Address-space info leaks** — `kernel.kptr_restrict` / `dmesg_restrict` let
  unprivileged processes read kernel pointers and boot logs, handing an attacker
  the offsets that make a local exploit reliable.
- **Network spoofing / redirection** — accepting ICMP redirects or source-routed
  packets, or not doing reverse-path filtering, lets a hostile host on the
  network redirect or spoof traffic.
- **BPF / userfaultfd exposure** — subsystems that have been a recurring source
  of local-privilege-escalation bugs can be restricted to privileged users.

These aren't remote-root buttons; they're the difference between a local bug
being a dead end and being a reliable root exploit, and between a noisy network
neighbour being harmless and being able to man-in-the-middle you.

## How it's done

Settings live in `/etc/sysctl.d/*.conf` (applied at boot and via `sysctl -p`).
A commented, ready-to-use file is included here:
[`99-hardening.conf`](99-hardening.conf). Install and apply:

```bash
sudo cp 99-hardening.conf /etc/sysctl.d/99-hardening.conf
sudo sysctl --system          # apply all sysctl.d files now
```

The high-value entries, grouped:

### Memory / info-leak protection
```conf
kernel.kptr_restrict = 2      # hide kernel pointers from everyone
kernel.dmesg_restrict = 1     # only root reads the kernel ring buffer
kernel.yama.ptrace_scope = 1  # a process can only ptrace its own children
```

### Network stack
```conf
net.ipv4.conf.all.rp_filter = 1                 # reverse-path filter (anti-spoof)
net.ipv4.conf.all.accept_redirects = 0          # ignore ICMP redirects
net.ipv6.conf.all.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0            # don't send them either
net.ipv4.conf.all.accept_source_route = 0       # drop source-routed packets
net.ipv6.conf.all.accept_source_route = 0
net.ipv4.tcp_syncookies = 1                     # SYN-flood mitigation
net.ipv4.icmp_echo_ignore_broadcasts = 1        # don't amplify smurf attacks
net.ipv4.conf.all.log_martians = 1              # log impossible-source packets
```

### Restrict risky subsystems (test these — they can affect workloads)
```conf
kernel.unprivileged_bpf_disabled = 1   # BPF only for privileged users
net.core.bpf_jit_harden = 2            # harden the BPF JIT
kernel.kexec_load_disabled = 1         # block loading a new kernel at runtime
```

### A note on Docker and `ip_forward`
Docker **needs** `net.ipv4.ip_forward = 1` to route container traffic, and it
sets this itself. Do **not** force it to `0` in a hardening file — you'll break
container networking. This is the host-level cousin of the "don't policy-drop the
forward chain" warning in #31.

## How to verify

```bash
# Read the live value of any knob:
sysctl kernel.kptr_restrict
sysctl net.ipv4.conf.all.accept_redirects

# Confirm your whole file applied without error:
sudo sysctl --system 2>&1 | grep -i 'error\|unknown' || echo "all applied cleanly"

# Audit tools will grade these for you (next entries):
#   Lynis       -> hardening #35
#   docker-bench -> hardening #34
```

If `sysctl --system` reports "unknown key" for an entry, that knob doesn't exist
on your kernel version — comment it out rather than leaving the error.

## Where this fits

- **#30 (SSH)** and **#31 (nftables)** hardened *services* and *packets* on the
  host; this entry hardens the **kernel** those run on.
- Settings here are graded automatically by **Lynis (#35)** and
  **docker-bench (#34)** — this is the manual version of what those scanners
  recommend, so you understand *why* before a tool tells you *what*.
- Container-level `sysctls:` (per-container, in compose) are a different scope;
  this file is the host.

## Links

- Kernel sysctl docs: <https://www.kernel.org/doc/Documentation/sysctl/>
- Yama / ptrace_scope: <https://www.kernel.org/doc/Documentation/admin-guide/LSM/Yama.rst>
- Related: #30 SSH, #31 nftables, #34 docker-bench, #35 Lynis
