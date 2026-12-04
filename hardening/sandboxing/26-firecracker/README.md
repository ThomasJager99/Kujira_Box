# 26 · Firecracker — the microVM engine under serverless

**Category:** sandboxing

This closes the isolation ladder from entries 19 → 24 → 25. gVisor put a
*software* kernel in the path; Kata gave each container a *real VM*. **Firecracker**
is the thing that makes that VM small and fast enough to be practical: a minimal
**virtual machine monitor (VMM)**, written in Rust by AWS, that boots a
stripped-down guest in ~125 ms and is the engine under **AWS Lambda and Fargate**.

---

## The idea

A normal hypervisor (QEMU) emulates a whole PC — BIOS, PCI bus, USB, dozens of
devices. Every one of those is code an escaping guest could attack. Firecracker
throws almost all of it away. A Firecracker microVM has:

- no BIOS, no PCI, no USB — it boots a Linux kernel directly;
- a tiny fixed set of **virtio** devices (net, block, vsock) and nothing else;
- the VMM process itself jailed with seccomp (entry 28) and run unprivileged.

The result: **a hardware-virtualized guest kernel (VT-x/KVM) with a minuscule
device-emulation attack surface**, that boots fast enough to wrap a single
function call. That is how a cloud can run untrusted tenant code, millions of
times, each in its own VM.

```
  QEMU VM:        full emulated PC  → strong isolation, big surface, slow boot
  Firecracker VM: kernel + virtio   → strong isolation, TINY surface, ~125ms boot
```

---

## How you actually use it

Firecracker is a VMM, **not** a drop-in Docker runtime on its own — you reach it
through one of these:

- **Kata Containers (entry 25) with the Firecracker hypervisor.** Point Kata's
  config at Firecracker instead of QEMU and your `runtime: kata` containers now
  boot as Firecracker microVMs. This is the common production path. (Caveat: with
  Firecracker, Kata needs block-device storage — `devmapper` — not overlayfs.)
- **firecracker-containerd** — a containerd runtime that runs each container (or
  pod) in its own Firecracker microVM.
- **Standalone / `ignite`** — boot an OCI image as a Firecracker VM directly for
  experiments (`ignite run <image>` behaves a lot like `docker run`, but it's a VM).

Requirements are the same hard gate as Kata: **`/dev/kvm`** and, on a cloud box,
**nested virtualization** enabled by the provider. No KVM → stay on gVisor.

```bash
ls -l /dev/kvm                         # must exist
# Firecracker boots from a kernel image + a rootfs block device, e.g.:
#   firecracker --api-sock /tmp/fc.sock
#   (then PUT the boot-source + drives over that socket, or use a config.json)
```

---

## When it earns its place

- **Dense, hostile, multi-tenant** workloads where you want VM-grade isolation
  *and* container-like speed/density — exactly Lambda's problem.
- A **throwaway test VM per CI job / per untrusted build** (ties to entry 08: a
  CI agent that needs the Docker socket is far safer as a Firecracker microVM).
- Anywhere Kata is already in use and you want faster boots + a smaller surface
  than QEMU gives.

For a single homelab box it is usually overkill — gVisor or Kata/QEMU cover most
needs. The value here is **understanding the mechanism**: this is what "serverless"
actually is under the hood, and it's a strong thing to be able to explain.

---

## Where it sits in the chain

- **19** landscape → **24 gVisor** (software kernel) → **25 Kata** (real VM) →
  **26 Firecracker** (the minimal VM *monitor* that makes per-workload VMs cheap).
- **28 (seccomp)** — Firecracker jails *itself* with a seccomp filter; the next
  entry is how you write one for your own containers.
- Climb the ladder as the trust in the workload drops and the hardware allows.

**Takeaway:** Kata proved you can give every container a real VM; Firecracker is
why that isn't prohibitively slow or fat. Strip the virtual hardware down to a
kernel plus virtio, jail the monitor, boot in a tenth of a second — that's the
isolation model the big clouds run untrusted code on.
