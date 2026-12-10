# 30 · SSH hardening

> Category: `host-hardening/` (new — this is its first entry)

Everything so far has hardened *containers*. But the containers run on a host,
and the host's front door is **SSH**. If someone gets a shell on the host as
root, no amount of `cap_drop` or seccomp on the containers matters — they own
the Docker daemon, which owns everything. So the host's own exposure is the
other half of the job, and `host-hardening/` is where it lives. SSH is where it
starts, because a public-facing SSH port is the single most-probed service on
the internet.

## The risk

An internet-reachable `sshd` on port 22 with password auth enabled is under
constant automated attack: botnets try `root` + dictionary passwords thousands
of times a day. A weak or reused password, or a forgotten account, is all it
takes. Even without a breach, the noise fills your logs and wastes resources.
The defenses are simple, well-established, and layer cleanly:

1. **Key-only auth** — take passwords out of the equation entirely.
2. **No direct root login** — force attackers (and you) through a named account.
3. **Reduce surface** — disable unused features, limit who may log in.
4. **Ban the probers** — fail2ban/CrowdSec (#11) at the edge.

## How it's done

All of this lives in `/etc/ssh/sshd_config` (or, better, a drop-in file under
`/etc/ssh/sshd_config.d/`). A commented, ready-to-use drop-in is included here:
[`99-hardening.conf`](99-hardening.conf).

### 1. Set up key auth FIRST (before you lock yourself out)

On your **client**:

```bash
ssh-keygen -t ed25519 -C "you@laptop"          # modern, short, fast key
ssh-copy-id -i ~/.ssh/id_ed25519.pub user@host # install the public key
```

Confirm you can log in with the key **in a second terminal** before you disable
passwords. This is the #1 rule of SSH hardening: never close the door you're
standing in until you've tested the new one.

### 2. Harden sshd (drop-in file)

Create `/etc/ssh/sshd_config.d/99-hardening.conf`:

```conf
# Authentication
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
AuthenticationMethods publickey

# Reduce surface
X11Forwarding no
AllowAgentForwarding no
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 20

# Limit who can log in (one of these, not both)
AllowUsers makko
# AllowGroups ssh-users

# Keep idle sessions from lingering
ClientAliveInterval 300
ClientAliveCountMax 2
```

> **Modern OpenSSH note:** on current distros the default cipher/MAC/KEX list is
> already strong (it dropped weak algorithms years ago), so you usually do **not**
> need to hand-pick `Ciphers`/`MACs`/`KexAlgorithms`. Only touch them if a
> compliance scan requires it — a bad hand-written list is more likely to break
> clients than to help.

### 3. Validate, then reload

```bash
sudo sshd -t                       # syntax check — do this BEFORE reloading
sudo systemctl reload ssh          # (or: sudo systemctl reload sshd)
```

`sshd -t` is non-negotiable: a typo that fails to parse can leave you unable to
reconnect. Test first, reload second, and keep your existing session open until
a fresh login succeeds.

### 4. Shrink exposure further (optional but worth it)

- **Don't expose 22 to the internet at all.** The best SSH hardening is making
  sshd unreachable from outside: put it behind your VPN/overlay (WireGuard, or
  your **Headscale/Tailscale** from the edge-stack days) and bind/firewall it to
  the overlay interface. Then brute-force simply can't reach it.
- **Changing the port** (e.g. 2222) cuts log noise but is *not* security — it's
  cosmetic. Do it for quieter logs, not for protection.
- **fail2ban / CrowdSec (#11)** to ban IPs that probe, if 22 must be public.

## How to verify

```bash
# 1. Password auth is actually refused (should NOT prompt for a password):
ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no user@host
# -> Permission denied (publickey).

# 2. Root login is refused:
ssh root@host
# -> Permission denied.

# 3. The running config reflects your settings (reads the EFFECTIVE config):
sudo sshd -T | grep -Ei 'permitrootlogin|passwordauthentication|pubkeyauthentication|maxauthtries'

# 4. Watch the prober noise drop (and confirm your own logins):
sudo journalctl -u ssh --since "1 hour ago" | grep -i 'failed\|accepted'
```

`sshd -T` prints the *effective* configuration after all drop-ins are merged —
it's the source of truth, more reliable than reading the files by eye.

## Links

- OpenSSH `sshd_config` manual: <https://man.openbsd.org/sshd_config>
- Mozilla OpenSSH guidelines: <https://infosec.mozilla.org/guidelines/openssh>
- Related: #11 fail2ban/CrowdSec, and the Headscale service (keep SSH off the public internet entirely)
