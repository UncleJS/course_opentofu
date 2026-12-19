# Module 09 Examples — Backends and Remote State

[![Module](https://img.shields.io/badge/module-09%20of%2018-blue?style=flat-square)](../09-backends-and-remote-state.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

## Table of Contents

- [Producer and consumer](#producer-and-consumer)
- [Moving the producer's state](#moving-the-producers-state)
- [Backend path from a variable](#backend-path-from-a-variable)
- [Encryption](#encryption)
- [Backend servers](#backend-servers)
- [Clean up](#clean-up)

Runnable examples for [Module 09](../09-backends-and-remote-state.md). Each directory is its own root module: `cd` into it and run `tofu init` there.

| Directory | What it shows | Needs |
|---|---|---|
| `producer/` | A root module with an explicit `backend "local"` that publishes outputs | Nothing |
| `consumer/` | `terraform_remote_state` reading the producer's outputs | `producer/` applied first |
| `early-eval-backend/` | A backend `path` built from a variable (`tofu init -var env=prod`) | Nothing |
| `encryption/` | State and plan encryption with `pbkdf2` + `aes_gcm`, migrating from plain state | A passphrase (16+ characters) |
| `http-backend/` | The `http` backend against a small state server you run with podman | The server from `http-backend/server` |
| `s3-compatible/` | The `s3` backend with `use_lockfile = true` against SeaweedFS | A SeaweedFS container |

`consumer/`, `http-backend/` and `s3-compatible/` contain an empty `.course-check-noplan` file: the course's automated check skips `tofu plan` there, because they need state or a server that a fresh checkout doesn't have.

## Producer and consumer

```bash
cd producer
tofu init
tofu apply            # creates terraform.tfstate with app_name, config_path, settings

cd ../consumer
tofu init
tofu apply            # reads ../producer/terraform.tfstate
cat output/client.ini
```

Running the consumer before the producer fails with `Unable to find remote state`.

[↑ Back to TOC](#table-of-contents)

## Moving the producer's state

Edit `producer/versions.tf` and change `path = "terraform.tfstate"` to `path = "state/producer.tfstate"`. Then:

```bash
cd producer
tofu plan                          # Error: Backend initialization required ... Backend configuration block has changed
tofu init -migrate-state           # copies the state to the new location (asks first; -force-copy skips the question)
tofu plan                          # No changes.
```

The local backend copies; it does not delete the old `terraform.tfstate`. Remove it yourself once the new location works, and remember the consumer still points at the old path.

[↑ Back to TOC](#table-of-contents)

## Backend path from a variable

```bash
cd early-eval-backend
tofu init                              # env defaults to dev → state/dev.tfstate
tofu apply
tofu init -reconfigure -var env=prod   # now state/prod.tfstate
tofu apply -var env=prod
ls state/                              # dev.tfstate  prod.tfstate
```

Pass the same `-var env=…` to `plan`/`apply` as to `init`. With a different value, OpenTofu stops with `Backend initialization required`. Variable validation does **not** run during `init`: `tofu init -var env=qa` succeeds and only `plan` rejects `qa`.

[↑ Back to TOC](#table-of-contents)

## Encryption

See [encryption/README.md](encryption/README.md).

[↑ Back to TOC](#table-of-contents)

## Backend servers

- [http-backend/README.md](http-backend/README.md): build and run the demo state server, then watch the GET/POST/LOCK/UNLOCK requests.
- [s3-compatible/README.md](s3-compatible/README.md): run SeaweedFS and keep state in a bucket with S3-native locking.

[↑ Back to TOC](#table-of-contents)

## Clean up

```bash
for d in producer consumer early-eval-backend encryption; do
  (cd "$d" && tofu destroy -auto-approve)
done
```

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
