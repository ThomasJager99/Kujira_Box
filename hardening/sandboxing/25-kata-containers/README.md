# 25 · Kata Containers — a real VM behind every container

**Category:** sandboxing

gVisor (entry 24) put a *software* kernel between the container and the host.
**Kata Containers** goes the whole way: it wraps each container (or pod) in a
**real, lightweight virtual machine** with its own guest kernel, booted by
hardware virtualization. The isolation boundary is no longer a user-space
reimplementation — it is the CPU's VT-x/AMD-V, the same wall that separates
cloud tenants.

---

## The idea

A Kata "container" is a microVM:

```
  normal:   container ───────────────────► HOST KERNEL          (shared)
  gVisor:   container ─► user-space kernel ─► host kernel        (software wall)
  Kata:     container ─► GUEST KERNEL ─► hypervisor ─► host      (hardware wall)
```

It still looks and behaves like a container — same OCI image, same `docker run`
or Kubernetes pod — but under the hood a slim hypervisor (QEMU, Cloud Hypervisor,
or **Firecracker** — entry 26) boots a minimal kernel and runs your container's
process inside it. An escape now has to break out of the container **and** out of
a hardware-virtualized guest kernel to reach the host. That is the strongest
isolation you can give a container short of a full separate machine.

---

## Requirements — this one needs real virtualization

Kata boots VMs, so the host must be able to:

- expose **`/dev/kvm`** (hardware virtualization enabled in BIOS/UEFI);
- on a cloud VM or a nested setup, **nested virtualization** must be turned on by
  the provider (`kvm_intel nested=1` / `kvm_amd nested=1`).

No KVM, no Kata. (This is the main reason to reach for gVisor instead on a host
where you cannot get nested virt.)

Check:

```bash
ls -l /dev/kvm            # must exist
egrep -c '(vmx|svm)' /proc/cpuinfo   # > 0 means CPU virt is available
```

---

## Install & register (outline)

Kata is distributed as `kata-runtime` / the `containerd` shim
`io.containerd.kata.v2`. The supported path is via `kata-deploy` (packages or a
Kubernetes DaemonSet); for a plain Docker/containerd host you install the Kata
release and add the runtime.

Docker `daemon.json`:

```json
{
  "runtimes": {
    "kata": { "path": "/usr/bin/kata-runtime" }
  }
}
```

```bash
sudo systemctl reload docker
docker run --rm --runtime=kata alpine uname -r
# prints the GUEST kernel version — different from `uname -r` on the host
```

Compose, per service:

```yaml
services:
  tenant-workload:
    image: some/untrusted:1.0.0
    runtime: kata        # this container runs in its own microVM
```

With containerd/Kubernetes it is a `RuntimeClass` instead of a Docker runtime —
the same concept, selected per pod.

---

## gVisor vs Kata — how to choose

| | **gVisor** (24) | **Kata** (25) |
|---|---|---|
| Boundary | user-space kernel (software) | guest kernel in a microVM (hardware) |
| Needs KVM / nested virt | no | **yes** |
| Isolation strength | strong | **strongest** (VM-grade) |
| Overhead | low–moderate | moderate–higher (boots a VM) |
| Compatibility | most of Linux, test exotics | near-full Linux (real kernel) |
| Best for | untrusted code, socket consumers, cheap hosts | hard multi-tenant isolation, hostile workloads, where VT-x is available |

Rule of thumb: **gVisor when you want a cheap sandbox and can tolerate the
compatibility edges; Kata when the workload is genuinely hostile or multi-tenant
and you have hardware virtualization to spend.**

---

## Where it sits in the chain

- **19** — the landscape; **24 (gVisor)** — the software-kernel rung; **this** —
  the microVM rung; **26 (Firecracker)** — the minimal VM monitor that Kata can
  boot, and the engine under AWS Lambda / Fargate.
- Everything from **03–05** (drop caps, read-only, limits) still applies *inside*
  the microVM — belt and braces.
- **08 (Docker socket)** — a Kata-wrapped CI agent or socket consumer is about the
  strongest answer to "this container needs dangerous access but I can't trust it."

**Takeaway:** containers trade isolation for speed by sharing the host kernel.
Kata buys that isolation back with a real per-container VM — the cloud-tenant
boundary, on your own box — when the workload is hostile enough to justify the
cost and the hardware supports it.
