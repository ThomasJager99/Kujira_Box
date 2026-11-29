# 21 — Verifying (and signing) images with cosign

Entry 15 asked *who made* an image; entry 20 pinned the *exact bytes* with a
digest. This entry closes the loop with **proof**: a cryptographic signature that
says "the entity I trust really did publish this image, and it hasn't been
tampered with since." **cosign** (part of the [Sigstore](https://www.sigstore.dev/)
project) is the tool that makes signing and verifying container images practical.

## The risk: a digest proves integrity, not origin

A digest guarantees the image didn't change — but not *who* stood behind it. If
an attacker publishes their own backdoored image and you pin *its* digest, the
digest is perfectly honest about the wrong thing. A **signature** ties the image
to an identity: "this exact image (by digest) was signed by `github.com/foo/bar`'s
release workflow." Now you can refuse anything that isn't signed by whom you
expect.

## Keyless signing: no keys to manage

cosign's modern mode is **keyless** — no long-lived private key to guard or leak.
Instead it uses short-lived certificates tied to an OIDC identity (a GitHub
Actions workflow, a Google account) and records the signature in a public
transparency log (Rekor). You verify against the *identity*, not a key file.

```bash
# verify an image was signed by a specific identity (keyless):
cosign verify \
  --certificate-identity-regexp 'https://github.com/.*' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/some/image:tag | jq .
```

If the signature is missing, or was made by a different identity, `cosign verify`
**fails** — that's your gate. Many official and GitHub-published images are
signed this way now; check the project's docs for the exact identity to pin.

## Signing your own images

When you build images in CI (your Gitea/Woodpecker), sign them so *your* future
self (or your cluster) can verify them:

```bash
# keyless sign in CI (uses the pipeline's OIDC identity):
cosign sign ghcr.io/you/app@sha256:...

# or classic key-pair signing:
cosign generate-key-pair
cosign sign --key cosign.key ghcr.io/you/app@sha256:...
cosign verify --key cosign.pub ghcr.io/you/app@sha256:...
```

Note you sign by **digest**, not tag — signing ties to exact bytes (entry 20),
so the two controls reinforce each other.

## Making it a gate, not a vibe

Verifying by hand is a start, but the point is to **enforce** it:

- **At deploy:** script a `cosign verify … || exit 1` before you pull/run a new
  image, so an unsigned or wrongly-signed image never starts.
- **In Kubernetes (later):** admission controllers like **Kyverno** or the
  **Sigstore policy-controller** can block any image lacking a valid signature
  cluster-wide.
- **Attestations:** cosign can also sign *attestations* — e.g. "here's the SBOM
  (entry 18) for this image" or SLSA build provenance (next entry). Signed SBOM =
  verifiable proof of exactly what shipped and who built it.

## How to verify (try it now)

```bash
# install cosign (static binary) and inspect what a verify looks like:
cosign version
# try verifying a signed image you use; adjust the identity to the project's:
cosign verify \
  --certificate-identity-regexp '.*' \
  --certificate-oidc-issuer-regexp '.*' \
  ghcr.io/anchore/syft:latest | jq '.[0].optional'
```

(Start permissive to *see* a signature exists, then tighten the identity/issuer
to exactly who you trust — a wide-open regexp verifies "signed by someone,"
which is weaker than "signed by the project.")

## Today's example

Today's service, **wg-easy**, is security-sensitive by nature — it's your VPN
front door. That's exactly the kind of image where "is this really the project's
build?" matters, and where you'd want a `cosign verify` gate (pinned to the
project's real signing identity) before letting a new version run. Pair it with
the digest pin from entry 20: **right bytes (digest) + right author (signature)**
is the two-lock supply-chain check.

## Links

- cosign: https://github.com/sigstore/cosign · https://docs.sigstore.dev/cosign/signing/overview/
- Keyless / verify: https://docs.sigstore.dev/cosign/verifying/verify/
- Kyverno image verification: https://kyverno.io/docs/writing-policies/verify-images/
