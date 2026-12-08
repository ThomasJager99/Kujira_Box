# 29 · AppArmor profiles

> Category: `runtime-security/`

Capabilities (#03) decide *which privileged operations* a container may perform.
Seccomp (#28) decides *which syscalls* it may call. **AppArmor** decides *which
files, capabilities, mounts and network operations a specific program is allowed
to touch* — a path-and-operation allow/deny list enforced by the kernel. It is a
**Mandatory Access Control (MAC)** layer: the rules are set by the host
administrator and the process cannot escape them, no matter what it runs as
inside the container.

These three stack. A process can hold a capability (cap) *and* be allowed the
syscall (seccomp) *and still* be denied by AppArmor because the profile says
"this binary may not write to `/etc`." Defence in depth: each layer catches what
the others let through.

AppArmor is the default MAC on Debian/Ubuntu (and thus most homelab hosts).
Red Hat / Fedora / CentOS use **SELinux** instead — same goal, different
mechanism; if `aa-status` says AppArmor isn't loaded, you're probably on an
SELinux host.

## The risk

Two things to recognise:

1. **People turn it off without knowing.** Copy-pasted compose files sometimes
   carry:

   ```yaml
   security_opt:
     - apparmor:unconfined
   ```

   This **removes** the profile Docker would otherwise apply, the same way
   `seccomp:unconfined` (#28) strips the seccomp profile. It is almost always a
   workaround for an undiagnosed denial — the right fix is to find what the
   program actually needs and allow *that*, not to remove the whole wall. Treat
   `apparmor:unconfined` as a red flag, like `privileged: true`.

2. **The default profile is broad.** When AppArmor is enabled on the host,
   Docker automatically applies a built-in profile called **`docker-default`**
   to every container. It's a sensible baseline (it blocks writes to sensitive
   `/proc` and `/sys` paths, mounting, etc.), but it is deliberately generic so
   that *any* image works. For a container whose job is narrow — a static web
   server, a single Go binary — you can write a much tighter profile that only
   permits what that one program does.

## How it's done

### 1. Confirm AppArmor is active

```bash
# Is the host LSM loaded?
aa-status

# Does Docker report it as a security option?
docker info --format '{{.SecurityOptions}}'
# look for: name=apparmor
```

### 2. See the profile a running container has

Docker applies `docker-default` unless told otherwise:

```bash
docker run -d --name web nginx
docker exec web cat /proc/1/attr/current
# -> docker-default (enforce)
```

### 3. Write a custom profile

A minimal profile that confines a program to reading its own files and denies
tampering with the OS. See [`custom-nginx.apparmor`](custom-nginx.apparmor) in
this folder for a commented, realistic example. The shape is:

```
#include <tunables/global>

profile docker-nginx flags=(attach_disconnected,mediate_deleted) {
  #include <abstractions/base>

  network inet tcp,
  network inet udp,

  # read-only to the OS; explicitly deny writing system dirs
  deny /bin/** wl,
  deny /sbin/** wl,
  deny /etc/** wl,
  deny /usr/** wl,

  # the app's own writable paths (allow just these)
  /var/cache/nginx/** rw,
  /var/run/** rw,
  /tmp/** rw,
}
```

`deny ... wl` = deny write and link. Everything not mentioned follows the
default deny/allow posture of the abstractions you included.

### 4. Load it into the kernel (on the host)

```bash
# -r replace, -W wait until loaded
sudo apparmor_parser -r -W /etc/apparmor.d/docker-nginx
```

### 5. Apply it to the container

```yaml
services:
  web:
    image: nginx:1.27-alpine
    security_opt:
      - apparmor=docker-nginx       # <- the profile name, not the filename
```

or with `docker run`:

```bash
docker run --security-opt apparmor=docker-nginx nginx:1.27-alpine
```

### Build the profile from real behaviour (don't guess)

Same philosophy as seccomp (#28): start permissive and *observe*, then tighten.

- **complain mode** logs what *would* be denied instead of blocking it:

  ```bash
  sudo aa-complain /etc/apparmor.d/docker-nginx   # log-only
  # ... exercise every feature of the app ...
  sudo aa-logprof                                 # review logged events, fold into the profile
  sudo aa-enforce /etc/apparmor.d/docker-nginx    # flip to blocking
  ```

- `aa-genprof` can bootstrap a brand-new profile interactively.

This is the AppArmor twin of seccomp's `SCMP_ACT_LOG` → observe → `SCMP_ACT_ERRNO`
loop: run in log mode, drive the app through its real paths, promote to enforce
once it's quiet.

## How to verify

```bash
# 1. The container is running under YOUR profile, in enforce mode:
docker exec web cat /proc/1/attr/current
# -> docker-nginx (enforce)

# 2. A denied operation actually fails:
docker exec web sh -c 'echo x > /etc/passwd'
# -> Permission denied   (even though root inside the container)

# 3. Denials are logged on the HOST:
sudo dmesg | grep -i apparmor
sudo journalctl -k | grep -i 'apparmor="DENIED"'
```

If step 2 *succeeds*, the profile isn't applied — check the `security_opt` name
matches the loaded profile (step 1), and that it isn't `unconfined`.

## When to use what

| Layer | Controls | Granularity | This series |
|-------|----------|-------------|-------------|
| Capabilities | privileged kernel operations | coarse (~40 buckets) | #03 |
| Seccomp | syscalls | fine (~350 calls) | #28 |
| **AppArmor** | **file paths, caps, mount, network, per-program** | **fine, path-aware** | **#29 (this)** |
| SELinux | labels/types, MLS | fine, label-based | RHEL hosts |

Keep `docker-default` on everything (it's free). Write a custom profile for the
narrow, internet-facing, or untrusted workloads where "this binary should only
ever touch *these* paths" is a statement you can make confidently.

## Links

- Docker AppArmor docs: <https://docs.docker.com/engine/security/apparmor/>
- AppArmor wiki: <https://gitlab.com/apparmor/apparmor/-/wikis/home>
- Related entries: #03 capabilities, #04 read-only rootfs, #28 seccomp, #27 Falco (detect what these prevent)
