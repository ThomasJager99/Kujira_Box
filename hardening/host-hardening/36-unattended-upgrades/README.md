# 36 · Unattended-Upgrades — automatic security patching

A homelab host accumulates CVEs the moment you stop looking. You can harden SSH (`30`), lock the firewall (`31`), tune the kernel (`32`), arm auditd (`33`) and still get owned through an unpatched `openssl`, `sudo` or `glibc` that a published exploit walks straight into. **The fix that both Lynis (`35`) and image-provenance thinking (`15`) keep pointing at is the dullest one: keep the box patched, automatically, so a patch landing doesn't depend on you remembering.**

On Debian/Ubuntu that control is **`unattended-upgrades`**: an apt helper that downloads and installs selected updates (by default, the **security** pocket) on a timer, logs what it did, and optionally reboots in a window you choose. This entry is a host control, not a container — there is nothing to `docker run`.

## What's the risk

- **Known, fixed, still exploitable.** A CVE in a system package is public *with a patch*. The gap between "patch exists" and "patch applied on my host" is pure, avoidable exposure — and it's the window scanners and bots live in.
- **Manual patching rots.** "I'll `apt upgrade` every weekend" survives about three weekends. Drift is the normal state of an un-automated host.
- **The host is the floor under everything.** Root on the host owns the Docker daemon, which owns every container (see `08`). Patching the host is not separate from container security — it *is* the base layer.

## How it's done

### 1. Install

```bash
sudo apt update
sudo apt install unattended-upgrades apt-listchanges
```

`apt-listchanges` is optional but useful — it summarises what changed in each upgrade (handy in the failure emails below).

### 2. Turn on the timers

Two tiny config files under `/etc/apt/apt.conf.d/` drive it:

- **`20auto-upgrades`** — *how often* apt wakes up (update lists, run the upgrade, autoclean).
- **`50unattended-upgrades`** — *what* gets upgraded and *how* (which origins, reboot policy, email, blocklist).

The quickest way to create `20auto-upgrades` and enable the systemd timers:

```bash
sudo dpkg-reconfigure --priority=low unattended-upgrades
```

…or just drop the two example files in this folder into `/etc/apt/apt.conf.d/` and edit. The work is done by two systemd timers that ship with apt — verify they're active:

```bash
systemctl status apt-daily.timer apt-daily-upgrade.timer
systemctl list-timers 'apt-daily*'
```

### 3. Choose what to patch (the key decision)

In `50unattended-upgrades`, `Unattended-Upgrade::Allowed-Origins` (or `Origins-Pattern`) is the allowlist of which repositories may auto-install. **Start with security only** — the conservative default — so you get CVE fixes without surprise feature/version churn:

```
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
    "${distro_id}ESMApps:${distro_codename}-apps-security";   // Ubuntu ESM
    "${distro_id}ESM:${distro_codename}-infra-security";       // Ubuntu ESM
};
```

Widen to `-updates` only if you understand you're now accepting non-security version bumps unattended. Pin anything fragile with:

```
Unattended-Upgrade::Package-Blacklist {
    "docker-ce";
    "containerd";
    "linux-image-";   // if you want to control kernel bumps + reboots yourself
};
```

Blocklisting `docker-ce`/`containerd` is a reasonable homelab choice: a surprise Docker-engine upgrade can restart the daemon and bounce every container mid-task. Patch those on your own schedule.

### 4. Reboots (handle deliberately)

Kernel, `glibc` and similar updates need a reboot to actually take effect. Pick one:

```
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-WithUsers "false";   // don't reboot out from under a logged-in session
Unattended-Upgrade::Automatic-Reboot-Time "04:00";        // quiet window
```

If you'd rather reboot yourself, leave `Automatic-Reboot "false"` and watch for `/var/run/reboot-required`. Either way, know that a half-applied kernel patch isn't protecting you until the reboot happens.

### 5. Tell me when it breaks

An auto-upgrade that silently fails is worse than none. Wire up failure notification:

```
Unattended-Upgrade::Mail "you@example.com";
Unattended-Upgrade::MailReport "on-change";   // or "only-on-error"
```

This needs a working local MTA / `mailx`. No mail relay in your homelab? You already run **ntfy** — point the post-invoke hook at it instead:

```
Unattended-Upgrade::Sender-Reply-To "";
// /etc/apt/apt.conf.d/99ntfy-notify
Unattended-Upgrade::Error-Report-Hook "/usr/local/bin/uu-ntfy.sh";
```

where `uu-ntfy.sh` does a `curl -d "unattended-upgrades failed on $(hostname)" https://ntfy.example/host-patching`. The point is simply: **a failure must reach your phone**, the same way Falco (`27`) and Diun alerts do.

## How to verify

```bash
# Dry run — show what WOULD be upgraded, change nothing:
sudo unattended-upgrade --dry-run --debug

# Confirm the timers are scheduled:
systemctl list-timers 'apt-daily*'

# Read the record of what it actually did:
sudo cat /var/log/unattended-upgrades/unattended-upgrades.log
less /var/log/dpkg.log

# Is a reboot pending from a patch?
[ -f /var/run/reboot-required ] && cat /var/run/reboot-required
```

Lynis (`35`) checks for this directly — once unattended-upgrades is armed, the `PKGS-7420` / "no automatic upgrade tool" suggestion drops off your report and your Hardening Index ticks up.

## Where it fits

- Closes the loop on **supply-chain** thinking: provenance (`15`) and pinning (`20`) get you a known-good *starting* image; unattended-upgrades keeps the **host underneath** from going stale.
- Complements container image updates (Diun/Watchtower notify/patch *containers*; this patches the *host OS* they run on — two different layers, both needed).
- It's one of the concrete suggestions **Lynis (`35`)** raises, and a line item on the **CIS** host checks that **docker-bench (`34`)** and Lynis both score.

## Links

- Debian wiki — UnattendedUpgrades: https://wiki.debian.org/UnattendedUpgrades
- Ubuntu server docs — automatic updates: https://ubuntu.com/server/docs/package-management
- `man unattended-upgrade`, `man apt.conf`
