# 31 · nftables (the host firewall underneath UFW)

> Category: `host-hardening/`

Entry #07 covered the UFW trap: Docker inserts its own rules into the kernel's
packet filter and **bypasses UFW** for published ports. To understand *why* that
happens — and to write host firewall rules Docker can't quietly step around —
you need to see the layer underneath the friendly front-ends. That layer is
**nftables**: the modern Linux kernel packet filter that replaced iptables.
UFW, firewalld, and `iptables` commands are all just different faces on top of
it. Docker programs it directly. Knowing nftables is how you stop guessing what
your firewall is actually doing and start reading it.

## The risk

Most people interact with the firewall only through UFW and assume `ufw status`
is the truth. It isn't — it's one ruleset among several the kernel evaluates in
order. When Docker adds a published port, it writes rules into its **own**
chains that are reached *before* UFW's, so:

- `ufw status` shows "deny" while the port is wide open to the LAN (#07).
- You can't express "allow this only from the VPN subnet" in UFW and have it
  reliably apply to container traffic.
- Rules you *think* are protecting the host may never be evaluated for the
  packets that matter.

Reading nftables directly removes the guesswork, and lets you add host rules in
a place (the `DOCKER-USER` chain / an `inet filter` hook) that actually sees
container-bound traffic.

## How it's done

### See the whole ruleset (the real source of truth)

```bash
sudo nft list ruleset
```

This prints **every** table, chain and rule the kernel will evaluate — UFW's,
Docker's, and anything else. Compare it to `ufw status` and the discrepancy
from #07 becomes visible: Docker's `ip filter` chains and `nat` rules for
published ports are right there.

### The nftables model (why it's clearer than iptables)

- **tables** hold chains, scoped to a family (`inet` = IPv4+IPv6 together).
- **chains** attach to a *hook* (`input`, `forward`, `output`, `prerouting`,
  `postrouting`) with a **priority** and a **policy** (`drop`/`accept`).
- **rules** match and act. One `nft` syntax, atomic reloads, sets and maps —
  no more juggling `iptables` + `ip6tables` + `ipset` separately.

### A minimal host firewall (standalone, not Docker)

For a host where you want explicit control, a baseline `inet filter` table —
see [`nftables.conf`](nftables.conf) in this folder for the full commented
file. The shape:

```nft
table inet filter {
  chain input {
    type filter hook input priority 0; policy drop;   # default-deny inbound
    ct state established,related accept
    iif "lo" accept
    ip protocol icmp accept
    tcp dport { 22, 80, 443 } accept                  # only what you serve
    # everything else hits the drop policy
  }
  chain forward { type filter hook forward priority 0; policy drop; }
  chain output  { type filter hook output  priority 0; policy accept; }
}
```

### Coexisting with Docker — the important part

Do **not** flush or policy-drop the `forward` chain if Docker is running; you'll
break all container networking. Docker expects to manage forwarding and NAT.
The supported place for *your* rules about container-bound traffic is the
**`DOCKER-USER`** chain, which Docker guarantees is evaluated first and never
overwrites:

```bash
# Only allow the LAN + VPN to reach published container ports; drop the rest.
# (iptables syntax here because DOCKER-USER is an iptables-nft chain Docker owns)
sudo iptables -I DOCKER-USER -i eth0 ! -s 192.168.1.0/24 -j DROP
```

So the division of labour is:

- **Host's own services** (sshd on 22, a bare-metal nginx) → your `inet filter`
  `input` chain.
- **Container published ports** → the `DOCKER-USER` chain (or, better, don't
  publish to `0.0.0.0` at all — bind `127.0.0.1` and reverse-proxy, #07/#09).

## How to verify

```bash
# Full effective ruleset (the truth):
sudo nft list ruleset

# Just your table:
sudo nft list table inet filter

# From ANOTHER machine, confirm only intended ports answer (ufw/nft can lie
# about Docker ports — a port scan from off-box cannot):
nmap -Pn <host-ip>

# Persist nftables across reboot (Debian/Ubuntu):
sudo systemctl enable --now nftables
# (nftables loads /etc/nftables.conf at boot)
```

The off-box `nmap` is the same verification principle as #07: don't trust the
firewall's self-report, test from the outside.

## Where this fits

- **#07 (UFW trap)** told you Docker bypasses UFW — **this entry** shows you the
  layer where that bypass actually lives and how to read/augment it.
- **#06 (network segmentation)** handles container-to-container and egress at
  the Docker-network level; nftables handles host-level ingress.
- **#30 (SSH)** restricts *who* can authenticate; nftables restricts *whether
  the packet even reaches sshd*.

## Links

- nftables wiki: <https://wiki.nftables.org>
- Docker + iptables (`DOCKER-USER`): <https://docs.docker.com/engine/network/packet-filtering-firewalls/>
- Related: #06 network segmentation, #07 docker-ufw-trap, #30 SSH
