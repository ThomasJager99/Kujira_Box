# 35 · Lynis — audit the whole host, get a hardening score

**#34 docker-bench** graded your *Docker* setup. **Lynis** widens the lens to the
**entire host**: bootloader, kernel, authentication, file permissions, SSH,
firewall, logging/auditd, installed packages, malware tooling, time sync, and
more — hundreds of checks. It prints per-test results, a list of **warnings** and
**suggestions**, and a single headline **Hardening Index** (0–100) so you can
track the box getting tighter over time.

It's the general-purpose counterpart to docker-bench, and it audits a lot of
exactly what this host-hardening block built: SSH (#30), the firewall (#31),
kernel sysctl (#32) and auditd (#33). Run it last and it tells you whether all of
that actually landed.

## What's the risk

- **You can't harden what you never measured.** A host accretes drift —
  a service left enabled, a world-readable file, password auth that crept back,
  no auditd. Lynis surfaces the whole list in one pass instead of you
  remembering to check each thing.
- **No baseline, no progress.** The Hardening Index gives you a number to move:
  audit → fix suggestions → re-audit → watch it climb. Without it, "is the host
  secure?" stays a vibe.

## How it's done

Lynis is a host tool (a big shell script by CISOfy). It is **read-only** — it
inspects and reports, it changes nothing. Don't containerize it; it audits the
kernel/host it runs on.

```bash
# Option A — distro package (simplest):
sudo apt install lynis

# Option B — run the latest straight from upstream (git; package often lags):
git clone https://github.com/CISOfy/lynis.git
cd lynis && sudo ./lynis audit system

# Run a full system audit (as root for full coverage):
sudo lynis audit system
```

Useful flags:

```bash
sudo lynis audit system --quick          # non-interactive, don't pause
sudo lynis audit system --profile /etc/lynis/custom.prof
sudo lynis show groups                    # list test categories
sudo lynis audit system --tests-from-group "authentication,ssh,firewalls"
```

## Reading the output

- **[WARNING]** — real issues; work these first.
- **Suggestions** — graded recommendations; most link to a `LYNIS-xxxx`
  reference you can look up for the why and the fix.
- **Hardening index: NN** — the headline score. Don't chase 100 blindly; chase
  *understood* improvements. Some suggestions you'll consciously skip on a
  home-lab.
- Full detail: **`/var/log/lynis.log`**; machine-readable results:
  **`/var/log/lynis-report.dat`** (grep `warning[]` / `suggestion[]` /
  `hardening_index=`).

```bash
grep -E 'warning\[\]|suggestion\[\]|hardening_index' /var/log/lynis-report.dat
```

## Tuning — a custom profile

Lynis is noisy by default; curate it so re-runs are signal, not noise. Put
overrides in **`/etc/lynis/custom.prof`** (see `custom.prof.example` in this
folder) — skip tests that don't apply, set your SSH/password expectations, and
record *why* you skipped something. Never edit the shipped `default.prof`; your
`custom.prof` layers on top of it.

A common move: once you've acted on a suggestion you're deliberately not taking
(e.g. you run SSH only over Headscale so a public-SSH warning is moot), add a
`skip-test=` line with a comment, so the next audit's warning list is all things
that still matter.

## How to use it (the loop)

1. `sudo lynis audit system` → note the Hardening Index + warnings.
2. Fix the warnings and the suggestions you accept (often: enable auditd #33,
   tighten SSH #30, set sysctl #32, install a firewall #31 — the very things
   this block covers).
3. Record deliberate skips in `custom.prof`.
4. Re-audit; confirm warnings cleared and the index rose.
5. Re-run periodically (or wire `--cronjob` into a weekly job that mails the
   report).

## Where this sits in the series

- **Whole-host auditor**, next to #34 docker-bench (Docker-only) — same "measure,
  then fix" discipline, wider scope.
- It scores the rest of host-hardening (#30–#33) and points at what's next:
  **#36 unattended-upgrades** (keep packages patched) is a suggestion Lynis
  itself will raise.

## Links

- Lynis (CISOfy): <https://cisofy.com/lynis/>
- Source: <https://github.com/CISOfy/lynis>
- Controls / test reference: <https://cisofy.com/lynis/controls/>
