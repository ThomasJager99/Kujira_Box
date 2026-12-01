# 23 · Image Forensics — `docker history` & `dive`

**Category:** supply-chain

A container image is not a black box — it is a stack of read-only layers, and
every layer is permanent. If a secret, a key, or a 400 MB build cache landed in
one layer, it is **still in the image** even when a later layer deletes it. This
entry is about *looking inside* the thing you ship: proving what is in each
layer, catching leaked secrets, and cutting the bloat and the attack surface
that comes with it.

Where entry 18 (Syft) answers *"what packages are installed?"*, this entry
answers *"what is physically in each layer, and how did it get there?"*

---

## The threat: layers are append-only

A classic leak:

```dockerfile
COPY . /app            # <- the whole repo, incl. .env and .git, enters a layer
RUN rm /app/.env       # <- a LATER layer records a deletion — the file is NOT gone
```

The final image "doesn't have" `.env` when you `ls` a running container, but the
byte content is sitting in the earlier layer. Anyone who pulls the image can
`docker save` it and read it straight out of the tar. The same happens with:

- API tokens / SSH keys passed as build args (`ARG` / `ENV` are visible forever),
- credentials in a `RUN curl -u user:pass ...`,
- a private cert copied in to build and "removed" afterwards.

**Deleting in a later layer is not removing. The only fix is to never let it
enter a layer** (multi-stage builds, `--secret` mounts, `.dockerignore`).

---

## Tool 1 — `docker history` (built in, zero install)

```bash
docker history --no-trunc <image>
```

Reads the layer list top to bottom: the command that created each layer and its
size. It is the fast first look — you spot the fat `COPY`, the suspicious
`RUN ... curl`, the `ENV TOKEN=...` baked in plain sight.

Inspect build args and env that shipped with the image:

```bash
docker image inspect <image> --format '{{json .Config.Env}}'
docker image inspect <image> --format '{{json .Config}}'
```

---

## Tool 2 — `dive` (the deep look)

[`wagoodman/dive`](https://github.com/wagoodman/dive) opens an image layer by
layer and shows **which files each layer added, changed or removed**, plus an
*efficiency* score (how much space is wasted by files that get overwritten or
deleted in later layers).

Run it with no install, against the Docker socket read-only:

```bash
docker run --rm -it \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  wagoodman/dive:latest <image>
```

In the TUI you walk the layers and watch the filesystem tree change. A deleted
secret shows up as a modification in a later layer — proof it is still down in
the stack.

### Gate it in CI

`dive` has a non-interactive mode that fails a build when efficiency drops or
wasted space crosses a threshold:

```bash
CI=true dive <image> \
  --lowestEfficiency=0.95 \
  --highestWastedBytes=20MB \
  --highestUserWastedPercent=0.10
```

Wire this after your image build (GitHub Actions, Woodpecker) so a bloated or
leaky image never gets pushed to the registry.

---

## Applying it

- **Before pushing** any image you built, run `dive` once and `docker history`
  on the final tag. Treat an unexplained layer the way you treat an unexplained
  open port.
- **Fix leaks at the source**, not with a trailing `rm`:
  - multi-stage builds — the secret stays in the builder stage, the final stage
    only `COPY --from=builder` the artifact;
  - `RUN --mount=type=secret,...` (BuildKit) so a token is available during the
    build but written to **no** layer;
  - a real `.dockerignore` so `.env`, `.git`, `node_modules` never reach `COPY .`.
- **Shrink the base.** Fewer files = fewer CVEs = smaller blast radius. Pair this
  with distroless/alpine bases and with read-only rootfs (entry 04).

---

## Where it sits in the chain

- **18 (Syft)** lists the *packages*; this entry inspects the *files and layers*.
  Run both — they catch different problems.
- **14 (Secrets)** — this is how you *verify* a secret didn't leak into the image
  despite your best intentions.
- **20 (Pin by digest)** — once you have vetted an image's layers, pin the exact
  digest so the thing you inspected is the thing that actually runs.
- **15/16/17 (provenance & scanners)** tell you about *known* CVEs; `dive` and
  `history` show you *your own* mistakes, which no scanner will flag.

**Takeaway:** you cannot secure what you cannot see. Before an image leaves your
machine, read its layers — the deletion you trusted is still in there.
