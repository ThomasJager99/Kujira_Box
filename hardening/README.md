# Hardening 🛡️

A running collection of **container & homelab security** techniques — one topic
at a time, the same way the service catalog grows. Each entry is a short,
practical note: *what the risk is, how to defend against it, and how to verify
it actually worked.*

The guiding idea: **a container is a boundary, not a guarantee.** Most of these
stacks run on hardware you own and some of them face the internet. This rubric
is how we make sure that even a compromised or malicious image can do as little
as possible — and how to check what you run *before* you run it.


<p align="center">
  <img src="../assets/logos/security_logo.png" width="180">
</p>

<br>


## How it's organised

Three blocks. They're interleaved day to day (so it's not ten days of one
flavour), but they group like this:

- **A — Protect containers from the host.** Even internet-facing ones.
  Least-privilege compose, the Docker socket, network isolation, reverse
  proxy + auth, rootless engines, host firewall.
- **B — Vet what you download.** Supply-chain: image provenance, CVE scanning,
  pinning by digest, signatures, inspecting layers.
- **C — Sandboxes for untrusted code.** VMs vs containers, disposable test
  environments, running something sketchy without getting burned.

## Format of each entry

Every topic is its own folder with a `README.md` (the explanation) and, where
code makes it concrete, an example file you can copy:

```
hardening/
├── README.md                     ← this index
└── <nn>-<topic>/
    ├── README.md                 ← the risk → the fix → how to verify
    └── <example>.yml | *.sh | *.tf   ← a working example (when useful)
```

Compose/YAML and shell carry most of it. A few topics (throwaway test VMs, host
provisioning) ship a **Terraform** example instead — that's where "declare the
infrastructure" is the right tool, as opposed to hardening a container, which
lives in the compose file.

## Entries

### 🧱 Container isolation

- [01 - Threat model & baseline](01-threat-model/)
- [02 - Drop root](container-isolation/02-drop-root/)
- [03 - Drop capabilities](container-isolation/03-capabilities/)
- [04 - Read-only rootfs](container-isolation/04-read-only-rootfs/)
- [05 - Resource limits](container-isolation/05-resource-limits/)
- [12 - Rootless Docker](container-isolation/12-rootless-docker/)
- [13 - Podman](container-isolation/13-podman/)
- [38 - Capstone](38-capstone/)

### 🌐 Network & access

- [06 - Network segmentation](network-and-access/06-network-segmentation/)
- [07 - The Docker/UFW trap](network-and-access/07-docker-ufw-trap/)
- [08 - The Docker socket](network-and-access/08-docker-socket/)
- [09 - Reverse proxy + TLS](network-and-access/09-reverse-proxy-tls/)
- [10 - Forward auth / SSO](network-and-access/10-forward-auth-sso/)
- [11 - fail2ban / CrowdSec](network-and-access/11-fail2ban-crowdsec/)

### 📦 Supply chain

- [14 - Secrets](supply-chain/14-secrets/)
- [15 - Image provenance](supply-chain/15-image-provenance/)
- [16 - Scanning images with Docker Scout](supply-chain/16-docker-scout/)
- [17 - A second opinion with Grype](supply-chain/17-grype/)
- [18 - SBOMs with Syft](supply-chain/18-syft/)
- [20 - Pinning images by digest](supply-chain/20-pin-by-digest/)
- [21 - Verifying & signing images with cosign](supply-chain/21-cosign/)
- [22 - Build provenance & SLSA](supply-chain/22-build-provenance/)
- [23 - Image Forensics (history & dive)](supply-chain/23-docker-history-dive/)
- [37 - SOPS + age](supply-chain/37-sops-age/)

### 🧪 Sandboxing

- [19 - Micro-VMs: Docker Sandboxes](sandboxing/19-docker-sandboxes/)
- [24 - gVisor](sandboxing/24-gvisor-runtime/)
- [25 - Kata Containers](sandboxing/25-kata-containers/)
- [26 - Firecracker](sandboxing/26-firecracker/)

### 🚨 Runtime Security

- [27 - Falco](runtime-security/27-falco/)
- [28 - Seccomp](runtime-security/28-seccomp/)
- [29 · AppArmor](runtime-security/29-apparmor/)

## 🛡️ host-hardening

- [30 - SSH](host-hardening/30-ssh/)
- [31 - nftables](host-hardening/31-nftables/)
- [32 - kernel sysctl](host-hardening/32-kernel-sysctl/)
- [33 - auditd](host-hardening/33-auditd/)
- [34 - CIS docker-bench](host-hardening/34-docker-bench/)
- [35 - Lynis](host-hardening/35-lynis/)
- [36 - Unattended upgrades](host-hardening/36-unattended-upgrades/)

## Using these

The hardening blocks slot straight into the service stacks in
[`docker_compose_services/`](../docker_compose_services/). Where a service's
compose shows a commented hardening section, these entries are the *why* and
the *how far you can push it* behind that section.

> Homelab-honest: none of this is "enterprise zero-trust." It's the realistic
> set of moves that cut your blast radius by a lot, for a single person running
> their own box.
