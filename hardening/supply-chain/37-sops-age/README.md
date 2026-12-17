# 37 · SOPS + age — commit your secrets to git, encrypted

Entry `14` laid out the secrets ladder: **(1)** gitignore + `chmod 600` plaintext, **(2)** Docker secrets, **(3) encrypt the values so the file is safe to commit**, **(4)** a full secrets manager (Vault/OpenBao/Infisical). This entry builds **step 3** — the sweet spot for a git-driven homelab. You keep secrets *in the repo*, next to the compose that uses them, under version control — but encrypted, so the repo staying private is no longer the only thing protecting them.

The tools: **[SOPS](https://github.com/getsops/sops)** (Secrets OPerationS, by the original Mozilla team, now CNCF) is the editor/encryptor; **[age](https://github.com/FiloSottile/age)** is the modern, tiny encryption backend it uses (the sane default instead of PGP). Current: SOPS **v3.13.3**, age **v1.4.0**.

## What's the risk

- **A plaintext `.env` is one mistake from public.** `.gitignore` is a convention, not a lock: a `git add -f`, a misconfigured backup, a shared tarball, a teammate who clones and copies — any of them leaks it. "The repo is private" is not encryption.
- **Secrets sprawl.** Postgres passwords, API keys, SMTP creds, `APP_KEY`s scattered across a dozen `.env` files are impossible to rotate or audit when none of them can safely live in the one system that tracks change — git.
- **All-or-nothing files.** You *want* `docker-compose.yml` readable in git (it's documentation). You *don't* want the password in it. You need to encrypt **values, not whole files**.

## Why SOPS+age specifically

SOPS encrypts **only the values** in a YAML/JSON/ENV/INI file and leaves the **keys readable**, so a diff still shows *which* secret changed (not the secret). age gives you a one-line keypair with no PGP keyring, no web-of-trust, no expiry ceremony. Together: `git diff` stays meaningful, the private key lives off-repo, and decryption is a single command at deploy time.

## How it's done

### 1. Install + make an age key

```bash
# Debian/Ubuntu
sudo apt install age
# SOPS: grab the release binary from github.com/getsops/sops/releases (apt lags)

# Generate your keypair:
mkdir -p ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt
chmod 600 ~/.config/sops/age/keys.txt
# Prints the PUBLIC recipient: age1xxxxxxxx...   <-- this goes in .sops.yaml
```

> **age 1.4.0 note:** `age-keygen` now defaults to **post-quantum** keys. They work with current SOPS/age, but if you hit an "unknown recipient type" against older tooling, generate a classic key with the same command on an older age, or keep your toolchain current on both the machine that encrypts and the one that decrypts.

The **private** key (`keys.txt`) is the one thing that must never touch the repo. Keep it in your password manager / a backup you control. Lose it = lose the secrets (that's the point).

### 2. Tell SOPS what to encrypt — `.sops.yaml`

Commit a `.sops.yaml` at the repo root with **creation rules**: which files get encrypted, to which recipients, and which fields. See `.sops.yaml.example` in this folder. The `encrypted_regex` keeps structural keys readable and encrypts only value-bearing ones.

### 3. Encrypt / edit

```bash
# Encrypt a plaintext file IN PLACE (keys stay readable, values become ciphertext):
sops --encrypt --in-place secrets.enc.yaml

# The normal workflow — never handle plaintext on disk at all:
sops secrets.enc.yaml        # opens $EDITOR with it decrypted; re-encrypts on save
```

A committed encrypted file looks like `postgres_password: ENC[AES256_GCM,data:...,tag:...]` plus a `sops:` metadata block — safe to `git add`, readable diffs, secret bytes opaque.

### 4. Decrypt at deploy time

```bash
# To a file the compose reads, then shred it after `up`:
sops --decrypt secrets.enc.yaml > secrets.yaml

# Or inject straight into the process env (no plaintext file):
sops exec-env secrets.enc.env 'docker compose up -d'
```

SOPS finds the private key via `SOPS_AGE_KEY_FILE` or the default `~/.config/sops/age/keys.txt`. In CI, put the age key in a CI secret and export `SOPS_AGE_KEY`.

### 5. Rotate

Add/remove a recipient in `.sops.yaml`, then `sops updatekeys secrets.enc.yaml` re-wraps the data key for the new recipient set — without decrypting the payload to disk. To rotate the data key itself: `sops --rotate --in-place`.

## How to verify

```bash
# The committed file must show ciphertext, not your password:
grep -i password secrets.enc.yaml          # -> ENC[AES256_GCM,...]
git show HEAD:secrets.enc.yaml | grep ENC   # confirm what's IN git is encrypted

# Round-trip works with your key:
sops --decrypt secrets.enc.yaml >/dev/null && echo "decrypt OK"

# Belt-and-braces: a plaintext leak guard in CI (fail if a raw secret is committed).
```

## Where it fits

- **Completes supply-chain / secrets hygiene:** provenance (`15`) + pinning (`20`) + signing (`21`) secure the *images*; SOPS+age secures the *secrets* that sit beside them in the same repo.
- It's **step 3 of the `14` ladder** — the practical stopping point before standing up a full secrets manager. When you outgrow it (dynamic secrets, leasing, audit), step 4 is Vault/OpenBao/Infisical (all in the service catalogue).
- Pairs with **PostgreSQL** (day 15): the DB superuser password is exactly the value you encrypt here instead of leaving plaintext in `.env`.

## Links

- SOPS: https://github.com/getsops/sops
- age: https://github.com/FiloSottile/age
- SOPS docs: https://getsops.io/
