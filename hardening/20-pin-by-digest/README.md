# 20 — Pinning images by digest (`@sha256:…`)

Back to supply chain. You already pin versions — `postgres:16-alpine` instead of
`:latest`. Good, but a tag is still a **mutable label**: whoever owns the
repository can re-push a *different* image to the same tag tomorrow. `:16-alpine`
today and `:16-alpine` next month can be different bits. A **digest** closes that
gap — it names the exact image by the hash of its content, and it can never point
at anything else.

## The risk: tags lie, digests can't

A tag is a pointer; a digest is the thing itself.

- `postgres:16-alpine` → "whatever is currently tagged 16-alpine" (can change).
- `postgres@sha256:9b2c…` → "exactly this image, byte for byte" (can't change).

Why it matters for security:

- A compromised or malicious maintainer can overwrite a tag with a backdoored
  image; your next `docker pull` silently gets it.
- `:latest` (and even `:16`) drift over time — your "known-good" deployment
  quietly becomes a different build.
- Reproducibility: a digest guarantees staging and production run the *identical*
  image, not "the same tag on a different day."

A digest is content-addressed: change one byte and the hash changes, so a pinned
digest is tamper-evident by construction.

## How to pin

Find the digest of an image you trust right now:

```bash
# after pulling, or for a local image:
docker inspect --format='{{index .RepoDigests 0}}' postgres:16-alpine
# → postgres@sha256:9b2c...

# without pulling the whole image (reads the registry manifest):
docker buildx imagetools inspect postgres:16-alpine
```

Then pin it in compose — keep the human-readable tag in a comment so you still
know *what* it is:

```yaml
# postgres:16-alpine  (pinned 2026-11-28)
image: postgres@sha256:9b2c0e8f...e41
```

That's it. The tag-in-a-comment + digest-in-the-field is the standard pattern:
readable *and* immutable.

## The trade-off (and how to live with it)

A digest doesn't update itself — you won't get the next security patch until you
**consciously re-pin** a new digest. That's a feature (no surprise changes) but
it's work. Two ways to handle it:

- **Manually, deliberately:** when you want to update, re-run `imagetools inspect`,
  read the changelog, swap the digest, note the date. Updating becomes a reviewed
  action, not an accident.
- **Automated PRs:** tools like **Renovate** or **Dependabot** watch for new
  digests behind a tag and open a pull request bumping the pin — you still review
  and merge, but you don't hunt for hashes. (Fits your Gitea/Woodpecker setup.)

## Where it's worth it

You don't have to digest-pin every image in your homelab. Prioritize:

- Anything exposed to the internet or holding data (databases, your reverse
  proxy, auth).
- The base images in your own Dockerfiles (`FROM foo@sha256:…`) — this is where a
  supply-chain swap hurts most.
- Images from smaller/less-official publishers, where a tag move is more likely.

Official pinned-version tags for low-risk internal tools are usually fine as-is;
spend the digest discipline where a silent swap would actually bite.

## How to verify (try it now)

```bash
# get a digest, pin it, and prove it resolves to the same image:
docker pull healthchecks/healthchecks:v5.0.3
docker inspect --format='{{index .RepoDigests 0}}' healthchecks/healthchecks:v5.0.3
# put that healthchecks/healthchecks@sha256:... in your compose and `up -d`
# docker will pull exactly those bits, every host, every time.
```

## Today's example

Today's service, **Healthchecks**, runs two images — the app and `postgres`.
That's a perfect pair to practice on: pin *both* by digest (app + database), tag
in a comment, and you've frozen the exact stack. Then set a reminder (or a
Renovate rule) to revisit the pins when you want patches — deliberately, not by
accident.

## Links

- Docker: pulling by digest — https://docs.docker.com/reference/cli/docker/image/pull/
- `docker buildx imagetools inspect` — https://docs.docker.com/reference/cli/docker/buildx/imagetools/inspect/
- Renovate (Docker digest pinning) — https://docs.renovatebot.com/docker/
