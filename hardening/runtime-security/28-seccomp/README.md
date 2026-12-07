# 28 · seccomp — shrink the syscall surface a container can touch

**Category:** runtime-security

A container talks to the host kernel through **system calls** — there are ~350 of
them, and most containers legitimately use a few dozen. Every syscall you leave
reachable is a door to a possible kernel bug (the exact doors the sandboxes in
24–26 wall off). **seccomp** (secure computing mode) lets you close the doors a
given container will never need: a kernel-enforced allow/deny list of syscalls,
applied per container, at almost zero cost.

Where **capabilities** (entry 03) are coarse ("may this process do admin-y
things?"), seccomp is **fine-grained** — it filters individual syscalls. They
stack: drop caps *and* filter syscalls.

---

## You already have one (know it)

Docker applies a **default seccomp profile** to every container unless you say
otherwise. It blocks ~44 dangerous/obscure syscalls (`keyctl`, `ptrace` in some
modes, `mount`, `reboot`, old `*_module` calls, etc.) while allowing normal
workloads. **Never disable it** — this is the anti-pattern to recognise:

```yaml
# DON'T. This removes the default filter and opens all ~350 syscalls.
security_opt:
  - seccomp:unconfined
```

`unconfined` shows up in a lot of copy-pasted compose files "to make it work."
It almost always means the real problem (a missing capability, a device) was
never diagnosed. Treat `seccomp:unconfined` the way you treat `privileged: true`.

---

## A custom (tighter) profile

For a service whose syscall needs you know, ship a **custom profile** that is
*stricter* than Docker's default — default-deny, then allow only what it uses:

```json
{
  "defaultAction": "SCMP_ACT_ERRNO",
  "architectures": ["SCMP_ARCH_X86_64", "SCMP_ARCH_X86", "SCMP_ARCH_X32"],
  "syscalls": [
    {
      "names": ["read","write","open","openat","close","stat","fstat","mmap",
                "brk","rt_sigaction","rt_sigprocmask","access","execve","exit_group",
                "clone","futex","epoll_wait","accept4","recvfrom","sendto","bind",
                "listen","socket","connect","nanosleep"],
      "action": "SCMP_ACT_ALLOW"
    }
  ]
}
```

```yaml
services:
  app:
    image: your/app:1.2.3
    security_opt:
      - seccomp=./app-seccomp.json
```

`SCMP_ACT_ERRNO` makes a blocked call fail with an error (the app sees `EPERM`);
`SCMP_ACT_LOG` *allows but logs* it — invaluable while building a profile.

---

## How to build the allow-list without guessing

Hand-writing a syscall list is painful and fragile. Generate it from the app's
real behaviour instead:

- **`SCMP_ACT_LOG`** — run the container with a log-everything profile, exercise
  all its features, then read which syscalls actually fired and allow exactly those.
- **oci-seccomp-bpf-hook** (Podman) — records a profile from a live run.
- **strace** — `strace -f -c -e trace=all` a representative run and collect the
  syscall names.
- Tools like **docker-slim** can emit a seccomp profile alongside a minified image.

Then flip `defaultAction` to `SCMP_ACT_ERRNO`, keep `SCMP_ACT_LOG` in staging for
a while to catch anything you missed, and only tighten to errno in production once
it's quiet.

---

## Where it sits in the chain

- **03 (capabilities)** = coarse privilege classes; **28 (seccomp)** = individual
  syscalls. Belt and braces — `cap_drop: ALL` plus a tight seccomp profile.
- **27 (Falco)** *watches* the syscall stream; seccomp *blocks* part of it. Falco
  tells you which syscall a compromise reached; seccomp is how you make sure it
  can't reach it next time.
- **24–26 (sandboxes)** wall off the whole kernel; seccomp is the cheap, always-on
  first cut you apply even without a sandbox. Firecracker (26) uses seccomp to jail
  its own VMM — same tool, one layer down.

**Takeaway:** the default Docker seccomp profile is already protecting you — don't
switch it off to "fix" a problem you haven't diagnosed. For anything sensitive,
go the other way: generate a default-deny profile from the app's real syscalls and
shrink its reach to the kernel to the minimum it actually needs.
