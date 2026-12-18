# Hardening checklist

Run this against any stack before calling it done. Each item links to the entry that explains it.

## Every container (Level 1 — always)
- [ ] Image pinned to a real tag, ideally `@sha256` digest (`20`) from a trusted source (`15`)
- [ ] `no-new-privileges:true` (`03`)
- [ ] `mem_limit` + `mem_reservation` + `cpus` + `pids_limit` set (`05`)
- [ ] `restart: unless-stopped`
- [ ] Secrets from an encrypted source via `${VAR:?}`, nothing baked into the image (`14`, `37`)
- [ ] No unnecessary published ports; needed ones bound to `127.0.0.1` behind the proxy (`07`, `09`)

## Per image (Level 2 — where it fits)
- [ ] `cap_drop: [ALL]`, adding back only what's required (`03`)
- [ ] Data/cache/search tiers on a `backend` network with `internal: true` (`06`)
- [ ] Non-root `user:` where supported (`02`)
- [ ] Tightened `seccomp` / `apparmor` profile if you built one (`28`, `29`)

## Opt-in (Level 3 — deliberate)
- [ ] `read_only: true` + `tmpfs` for stateless services (`04`)
- [ ] `docker-socket-proxy`, never a raw socket mount, for Docker-API consumers (`08`)
- [ ] Micro-VM runtime (gVisor/Kata) for untrusted or socket-consuming workloads (`19`, `24`, `25`)

## Supply chain
- [ ] Images scanned (`16` Scout / `17` Grype), fail-on-high in CI
- [ ] SBOM generated + stored (`18`)
- [ ] Own images signed (`21`) and built with provenance (`22`)
- [ ] Image layers inspected for leaked secrets (`23`)

## Host
- [ ] SSH key-only, no root login, ideally off the public internet (`30`)
- [ ] Firewall understood incl. `DOCKER-USER` + the UFW-bypass trap (`31`, `07`)
- [ ] Kernel sysctl hardened (`32`)
- [ ] `auditd` armed with Docker-aware rules (`33`)
- [ ] `unattended-upgrades` patching automatically (`36`)
- [ ] Graded with `docker-bench` (`34`) + `Lynis` (`35`); WARNs worked or consciously accepted

## Detection (not just prevention)
- [ ] `Falco` watching the syscall stream, alerts → ntfy (`27`)
- [ ] Backups exist AND a restore has actually been tested

## Final gut-checks (commands)
```bash
docker inspect $(docker ps -q) --format '{{.Name}} priv={{.HostConfig.Privileged}} {{.HostConfig.SecurityOpt}}'
docker exec app grep Cap /proc/1/status                         # CapEff 0000.. = gold (03)
docker exec db sh -c 'wget -qO- -T3 https://example.com'; echo $? # should FAIL (06)
sudo nmap -sT -p- <host-ip>                                      # from another box (07)
```
