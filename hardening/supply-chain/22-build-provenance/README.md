# 22 — Build provenance & SLSA: proving *how* an image was built

We've built up three facts about an image: entry 18 (SBOM) = **what's inside**,
entry 20 (digest) = **the exact bytes**, entry 21 (cosign) = **who signed it**.
One piece is still missing: **how and where it was built.** A valid signature
from the right identity still doesn't tell you the image came from the source you
think, built by the pipeline you think, without someone slipping an extra step
in. **Build provenance** — standardized by **SLSA** (*Supply-chain Levels for
Software Artifacts*) — is a signed statement answering exactly that.

## The risk: a signature doesn't prove the build

Signing proves an identity vouched for the bytes. It does **not** prove:

- which **source repo and commit** the image was built from,
- which **builder/CI** produced it (your Woodpecker, or an attacker's laptop),
- that no extra, unexpected build step was injected.

A compromised pipeline can sign a tampered image with a perfectly valid key.
Provenance closes that gap: it's a signed **attestation** that records the build
— source repo + commit SHA, the builder's identity, the build parameters — so you
can verify not just *that* it's signed, but *that it was built the way you
expect, from the code you expect*.

## What SLSA adds

SLSA is a framework of **levels**, roughly:

- **L1** — provenance *exists* (you can see how it was built).
- **L2** — provenance is *signed* by a hosted build service (harder to forge).
- **L3** — the builder is *hardened and isolated* (the build can't tamper with
  its own provenance).

You don't need L3 at home. The valuable step is L1→L2: your CI emits signed
provenance for every image, and you verify it before deploy.

## Generating provenance

Most of this is one step in CI. On **GitHub Actions** it's a drop-in:

```yaml
# after building+pushing by digest:
- uses: actions/attest-build-provenance@v2
  with:
    subject-name: ghcr.io/you/app
    subject-digest: sha256:...
    push-to-registry: true
```

With **cosign** directly (works in any CI, e.g. your Woodpecker/Gitea):

```bash
# attest a predicate (provenance/SBOM) about an image, keyless:
cosign attest --type slsaprovenance --predicate provenance.json \
  ghcr.io/you/app@sha256:...
```

Docker's own `docker buildx build --provenance=true --sbom=true` also attaches
provenance + SBOM attestations to the image at build time.

## Verifying it (the part that matters)

Provenance you never check is decoration. Verify before you trust:

```bash
# verify a cosign attestation, pinned to who/where you expect:
cosign verify-attestation --type slsaprovenance \
  --certificate-identity-regexp 'https://github.com/you/.*' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/you/app@sha256:... | jq .

# or, for GitHub-built artifacts, the gh CLI:
gh attestation verify oci://ghcr.io/you/app@sha256:... --owner you
```

A mismatch — wrong repo, wrong builder, missing attestation — fails the check.
Wire that `|| exit 1` into your deploy script (as with cosign in entry 21) and an
image without trustworthy provenance never runs.

## The full picture

Put the supply-chain block together:

| Question | Control |
|---|---|
| What's inside it? | SBOM — Syft (18) |
| Is it the exact bytes? | digest pin (20) |
| Who vouches for it? | signature — cosign (21) |
| How/where was it built? | **provenance — SLSA (22)** |

Each is a signed attestation about one image; together they turn "I pulled
something off the internet" into "I can prove what this is, where it came from,
and that it hasn't changed."

## Today's example

Today's tool, **Diun**, tells you the moment a new version of an image you run is
published. That's the perfect trigger for this entry's habit: *update available*
(Diun) → don't just pull it — **verify its provenance first** (was the new build
really produced by the project's real pipeline from its real source?), then pin
the new digest (20) and deploy. Notification and verification are two halves of
staying on top of your supply chain.

## Links

- SLSA: https://slsa.dev/ · provenance spec: https://slsa.dev/provenance/v1
- GitHub build provenance: https://docs.github.com/en/actions/security-for-github-actions/using-artifact-attestations/using-artifact-attestations-to-establish-provenance-for-builds
- cosign attest / verify-attestation: https://docs.sigstore.dev/cosign/verifying/attestation/
- `docker buildx` provenance: https://docs.docker.com/build/metadata/attestations/
