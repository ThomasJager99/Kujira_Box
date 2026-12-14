#!/usr/bin/env bash
# run-docker-bench.sh
# Run the CIS Docker Benchmark against THIS host via the official container.
#
# docker-bench inspects the host, the daemon, images and running containers, so
# it needs broad (read-only) access to the host — that's what the mounts and the
# --net/--pid/--userns host flags are for. It changes nothing; it only reports.
#
# Usage:  sudo ./run-docker-bench.sh            # print report to screen
#         sudo ./run-docker-bench.sh | tee bench-$(date +%F).log   # + save it
#
# Work the [WARN] lines. [INFO]/[NOTE] are judgement calls / context.

set -euo pipefail

# Pin the image for a reproducible run (hardening/supply-chain/20). The official
# image is slow-moving; the maintained fork is aquasecurity/docker-bench.
IMAGE="${DOCKER_BENCH_IMAGE:-docker/docker-bench-security:latest}"

docker run --rm \
  --net host \
  --pid host \
  --userns host \
  --cap-add audit_control \
  -e DOCKER_CONTENT_TRUST="${DOCKER_CONTENT_TRUST:-}" \
  -v /etc:/etc:ro \
  -v /usr/bin/containerd:/usr/bin/containerd:ro \
  -v /usr/bin/runc:/usr/bin/runc:ro \
  -v /usr/lib/systemd:/usr/lib/systemd:ro \
  -v /var/lib:/var/lib:ro \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  --label docker_bench_security \
  "$IMAGE" "$@"
