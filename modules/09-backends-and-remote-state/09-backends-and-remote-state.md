# Module 09 — Backends & Remote State

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-09-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Advanced-red)](.)
[![Time](https://img.shields.io/badge/Time-120%20min-lightgrey)](.)
[![OpenTofu](https://img.shields.io/badge/OpenTofu-1.13-yellow)](https://opentofu.org)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [What a Backend Does](#what-a-backend-does)
- [Choosing a Backend](#choosing-a-backend)
- [Local Backend Internals](#local-backend-internals)
- [Backend Settings From Variables (Early Evaluation)](#backend-settings-from-variables-early-evaluation)
- [HTTP Backend](#http-backend)
  - [Lab: a state server in a container](#lab-a-state-server-in-a-container)
- [S3 Backend](#s3-backend)
  - [Locking With `use_lockfile`](#locking-with-use_lockfile)
  - [Moving Off DynamoDB Locking](#moving-off-dynamodb-locking)
  - [S3-Compatible Stores](#s3-compatible-stores)
- [Partial Configuration and Credentials](#partial-configuration-and-credentials)
- [`tofu init` Backend Flags and Lock Handling](#tofu-init-backend-flags-and-lock-handling)
- [Backend Migration](#backend-migration)
- [Sharing Data Between Configurations](#sharing-data-between-configurations)
  - [`terraform_remote_state`](#terraform_remote_state)
  - [Alternatives](#alternatives)
- [State Encryption Basics (OpenTofu 1.7+)](#state-encryption-basics-opentofu-17)
  - [Encrypting Existing State](#encrypting-existing-state)
  - [What Goes Wrong](#what-goes-wrong)
  - [Turning Encryption Off Again](#turning-encryption-off-again)
  - [Going Further](#going-further)
- [Exercises](#exercises)
  - [Exercise 1: Move State to a New Location](#exercise-1-move-state-to-a-new-location)
  - [Exercise 2: Producer and Consumer on the HTTP Backend](#exercise-2-producer-and-consumer-on-the-http-backend)
  - [Exercise 3: Encrypt Existing State](#exercise-3-encrypt-existing-state)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

The local backend is fine while you work alone on one machine. When a team or a CI pipeline runs OpenTofu, state has to live in a shared place, and it needs a lock so two runs can't write it at the same time. This module covers:

- how backends work, and the backends you are most likely to meet
- how to move state between backends
- how one configuration reads another configuration's outputs
- how OpenTofu encrypts state

Every example runs offline. They use the `local` backend, a small HTTP state server you run with podman, and SeaweedFS as an S3-compatible store. Real cloud backends (AWS S3, GCS, Azure) work the same way; only the settings and credentials differ.

### Learning objectives

By the end of this module you can:

- Explain what a backend stores and how each backend locks state
- Pick a backend, knowing which ones support locking and workspaces
- Configure the `s3` backend with `use_lockfile = true`, against AWS or an S3-compatible store
- Use the `http` backend and know its request methods
- Keep credentials out of the configuration with partial configuration and environment variables
- Use variables in a backend block (early evaluation, OpenTofu 1.8+)
- Migrate state with `tofu init -migrate-state`, and know when to use `-reconfigure`, `-force-copy` and `-backend=false`
- Read another configuration's outputs with `terraform_remote_state`, and know the alternatives
- Encrypt state and plan files, migrate existing plain state to encrypted state, then enforce encryption

### Prerequisites

- [Module 05 — State Management](../05-state-management/05-state-management.md): what state is, locking basics, `tofu state` commands
- [Module 07 — Workspaces](../07-workspaces/07-workspaces.md): workspaces and how backends store them
- Rootless podman, for the optional HTTP and S3-compatible labs

[↑ Back to TOC](#table-of-contents)

---

## What a Backend Does

A backend decides two things:

1. **Where state is stored**: a local file, an object in a bucket, a row in PostgreSQL, a Kubernetes secret or an HTTP endpoint.
2. **How state is locked**: a lock file, a conditional write, a database advisory lock or a lease. While one `plan`/`apply` holds the lock, other runs wait or fail.

The `remote` backend (HCP Terraform / Terraform Enterprise style) can also run plans remotely. Most OpenTofu teams instead run `tofu` in their CI system with a plain storage backend.

A configuration has **at most one** backend block, inside `terraform {}`:

```hcl
terraform {
  backend "s3" {
    bucket       = "acme-tofu-state"
    key          = "network/terraform.tfstate"
    region       = "eu-west-1"
    use_lockfile = true
  }
}
```

With no backend block, OpenTofu uses the `local` backend and keeps `terraform.tfstate` in the working directory. If you change the backend block, you must run `tofu init` again. Until you do, every command stops with this error:

```
Error: Backend initialization required: please run "tofu init"

Reason: Backend configuration block has changed
```

```mermaid
flowchart LR
    CLI["tofu plan / apply"] -->|"1. lock"| B[(Backend)]
    CLI -->|"2. read state"| B
    CLI -->|"3. write new state"| B
    CLI -->|"4. unlock"| B
    B --- S["State<br/>(file, S3 object, DB row…)"]
    B --- L["Lock<br/>(lock file, .tflock, advisory lock…)"]
```

[↑ Back to TOC](#table-of-contents)

---

## Choosing a Backend

This table lists every backend built into OpenTofu 1.13. There are no backend plugins: if a backend isn't listed here, OpenTofu doesn't have it.

| Backend | Stores state in | Locking | Workspaces | Typical use |
|---|---|---|---|---|
| `local` | A file on disk | Yes (OS file lock) | Yes | Learning, one-person projects |
| `s3` | AWS S3 or an S3-compatible store | Yes: `use_lockfile` (an S3 object) or a DynamoDB table | Yes | AWS teams; self-hosted object stores |
| `gcs` | Google Cloud Storage | Yes | Yes | GCP teams |
| `azurerm` | Azure Blob Storage | Yes (blob lease) | Yes | Azure teams |
| `pg` | A PostgreSQL database | Yes (advisory locks) | Yes | Teams that already run PostgreSQL |
| `kubernetes` | A Kubernetes secret | Yes (lease) | Yes | State next to the cluster it manages |
| `consul` | Consul KV | Yes | Yes | Existing Consul users |
| `cos` | Tencent Cloud Object Storage | Yes | Yes | Tencent Cloud |
| `oss` | Alibaba Cloud OSS | Yes (Tablestore) | Yes | Alibaba Cloud |
| `http` | Any HTTP server that speaks the protocol | Optional (`lock_address`) | **No** | Custom or self-hosted state services (GitLab offers one) |
| `remote` | Services compatible with HCP Terraform / Terraform Enterprise | Yes | Yes (mapped to remote workspaces) | Existing remote-backend users |

Check these points before you choose:

- **Locking.** Never share state through a backend without locking.
- **Versioning or backups.** Object versioning in S3, GCS or Azure lets you restore an older state. Turn it on.
- **Access control.** Anyone who can read the state can read every secret in it. See [State Encryption Basics](#state-encryption-basics-opentofu-17).
- **Workspaces.** If you use [workspaces](../07-workspaces/07-workspaces.md), you can't use the `http` backend.

[↑ Back to TOC](#table-of-contents)

---

## Local Backend Internals

```hcl
terraform {
  backend "local" {
    path = "terraform.tfstate" # the default
    # workspace_dir = "terraform.tfstate.d"   # where non-default workspaces live
  }
}
```

The files involved:

| File | What it is |
|---|---|
| `terraform.tfstate` | State of the `default` workspace |
| `terraform.tfstate.backup` | The previous state, written before each update |
| `terraform.tfstate.d/<name>/terraform.tfstate` | State of workspace `<name>` |
| `.terraform.tfstate.lock.info` | Exists only while a run holds the lock |
| `.terraform/terraform.tfstate` | **Not state.** The cached backend configuration of this working directory |
| `.terraform/environment` | The selected workspace |

While an apply is running, the lock info file looks like this (real output, OpenTofu 1.13.12):

```json
{"ID":"192313d7-eb5e-1b3e-4dde-2612dcb3ca62","Operation":"OperationTypeApply","Info":"","Who":"root@6dd732601c08","Version":"1.13.12","Created":"2026-12-19T07:35:29.555862896Z","Path":"terraform.tfstate"}
```

If you run a second `tofu plan` in the same directory, it fails with `Error acquiring the state lock ... resource temporarily unavailable`. The lock is an OS file lock, so it only protects runs on the same machine. That is why teams need a remote backend.

The example in [`examples/producer`](examples/producer) declares the local backend explicitly, so changing its `path` is a real backend migration (see [Backend Migration](#backend-migration)).

[↑ Back to TOC](#table-of-contents)

---

## Backend Settings From Variables (Early Evaluation)

Since **OpenTofu 1.8**, a backend block can reference variables and locals. Their values must be known at `tofu init`, so they can't come from resource attributes or data sources. This removes the need for many wrapper scripts:

```hcl
# examples/early-eval-backend
variable "env" {
  type    = string
  default = "dev"
}

terraform {
  backend "local" {
    path = "state/${var.env}.tfstate"
  }
}
```

```bash
tofu init -var env=dev                     # state/dev.tfstate
tofu apply -var env=dev
tofu init -reconfigure -var env=prod       # switch this directory to state/prod.tfstate
tofu apply -var env=prod
```

Running this taught us these rules:

- Pass the **same** value to `init` and to `plan`/`apply`. If the value differs, OpenTofu stops with `Backend initialization required ... Backend configuration block has changed`.
- A variable with no value at `init` fails: `Unable to compute static value ... backend.local depends on var.env which is not available`.
- Variable `validation` does **not** run during `init`. `tofu init -var env=qa` succeeds, and only `plan` rejects `qa`.
- Use `-reconfigure`, not `-migrate-state`, to switch between environments. You want to point at a different state, not copy one state over the other.

With an S3 backend, the same idea gives you per-environment keys: `key = "app/${var.env}/terraform.tfstate"`. [Module 07](../07-workspaces/07-workspaces.md#alternatives-to-workspaces) compares this approach with workspaces.

[↑ Back to TOC](#table-of-contents)

---

## HTTP Backend

The `http` backend stores state with plain HTTP requests, so any service that implements the protocol can hold state. GitLab's managed state is one example.

```hcl
# examples/http-backend/versions.tf
terraform {
  backend "http" {
    address        = "http://127.0.0.1:8080/state/module-09"
    lock_address   = "http://127.0.0.1:8080/state/module-09"
    unlock_address = "http://127.0.0.1:8080/state/module-09"
    username       = "tofu"
    # password: from TF_HTTP_PASSWORD, never in the file
  }
}
```

The protocol, with OpenTofu's defaults:

| Operation | Request | Setting (default) | Notes |
|---|---|---|---|
| Read state | `GET address` | — | `404` means "no state yet" |
| Write state | `POST address?ID=<lock id>` | `update_method` (`POST`) | |
| Delete state | `DELETE address` | — | |
| Lock | `LOCK lock_address` | `lock_method` (`LOCK`) | The body is the lock info JSON. `423` or `409` means already locked |
| Unlock | `UNLOCK unlock_address` | `unlock_method` (`UNLOCK`) | |

Points to know:

- **Locking is optional.** Without `lock_address`, the backend doesn't lock at all.
- **Authentication** is HTTP basic auth: `username` and `password`, or `TF_HTTP_USERNAME` and `TF_HTTP_PASSWORD`. Custom headers go in `headers`. There is no `token` argument. For mutual TLS, use `client_certificate_pem`, `client_private_key_pem` and `client_ca_certificate_pem`.
- **Every setting** has a `TF_HTTP_*` environment variable (`TF_HTTP_ADDRESS`, `TF_HTTP_LOCK_ADDRESS`, …).
- **No workspaces.** `tofu workspace new dev` fails with `Failed listing workspaces: workspaces not supported`.

### Lab: a state server in a container

[`examples/http-backend/server`](examples/http-backend/server) contains a small Python server that implements the protocol and logs every request. [`examples/http-backend/README.md`](examples/http-backend/README.md) has the podman commands; the server keeps state in a named volume and reads the password from a podman secret. Here is the request log of `tofu init` followed by `tofu apply`:

```
"GET /state/module-09 HTTP/1.1" 404 -
"LOCK /state/module-09 HTTP/1.1" 200 -
"GET /state/module-09 HTTP/1.1" 404 -
"POST /state/module-09?ID=c53df34a-692a-49cb-1b67-ea4291a2729c HTTP/1.1" 200 -
"UNLOCK /state/module-09 HTTP/1.1" 200 -
```

While someone else holds the lock, a run keeps retrying for up to `-lock-timeout`. Then it gives up and shows who holds the lock:

```
Error: Error acquiring the state lock

Error message: HTTP remote state already locked: ID=manual-1234
Lock Info:
  ID:        manual-1234
  Operation: OperationTypeApply
  Who:       alice@laptop
```

[↑ Back to TOC](#table-of-contents)

---

## S3 Backend

```hcl
terraform {
  backend "s3" {
    bucket       = "acme-tofu-state"
    key          = "network/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true # server-side encryption of the object
    use_lockfile = true # S3-native locking, OpenTofu 1.10+
  }
}
```

Credentials come from the usual AWS sources: environment variables, `~/.aws` profiles (`profile = "..."`), SSO, or an instance or CI role (`assume_role { role_arn = "..." }`). Never put access keys in the backend block.

With workspaces, OpenTofu stores each non-default workspace under `workspace_key_prefix` (default `env:`). For example, workspace `dev` is stored at `env:/dev/network/terraform.tfstate`.

### Locking With `use_lockfile`

`use_lockfile = true` (OpenTofu **1.10+**) locks the state with an object named `<key>.tflock` next to it, here `network/terraform.tfstate.tflock`. OpenTofu creates the object with a conditional `PutObject`, so only one writer can succeed. A second run gets this error:

```
Error: Error acquiring the state lock

Error message: operation error S3: PutObject, https response error
StatusCode: 412, ... api error PreconditionFailed: At least one of the
pre-conditions you specified did not hold
```

These are the IAM permissions the identity that runs OpenTofu needs:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::acme-tofu-state"
    },
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"],
      "Resource": [
        "arn:aws:s3:::acme-tofu-state/network/terraform.tfstate",
        "arn:aws:s3:::acme-tofu-state/network/terraform.tfstate.tflock"
      ]
    }
  ]
}
```

Releasing the lock needs `s3:DeleteObject` on the `.tflock` object. If the bucket has versioning (it should), add a lifecycle rule that expires old versions, because every lock and unlock creates a new version of the `.tflock` object.

### Moving Off DynamoDB Locking

Older configurations lock with a DynamoDB table (`dynamodb_table = "tofu-locks"`). OpenTofu still supports this and hasn't deprecated it. For new setups, `use_lockfile` is the recommended choice because it needs no extra table. Terraform 1.11 and later deprecate DynamoDB locking, which matters for modules you share with Terraform users.

To switch safely:

1. Add `use_lockfile = true` and keep `dynamodb_table`. While both are set, a run must get both locks.
2. Run `tofu init -reconfigure` on every machine and pipeline. The state location doesn't change, so nothing is copied.
3. When everyone uses the new configuration, remove `dynamodb_table` and run `tofu init -reconfigure` again. You can delete the table later.

### S3-Compatible Stores

The `s3` backend also works with S3-compatible stores such as SeaweedFS, Garage, Ceph RGW and LocalStack. Point it at the store's endpoint and turn off the calls that only work on AWS:

```hcl
# examples/s3-compatible/versions.tf
terraform {
  backend "s3" {
    bucket = "tofu-state"
    key    = "module-09/terraform.tfstate"
    region = "us-east-1" # required, ignored by the store

    endpoints = {
      s3 = "http://127.0.0.1:8333"
    }
    use_path_style              = true # http://host/bucket/key
    skip_credentials_validation = true # no STS
    skip_requesting_account_id  = true # no IAM/STS
    skip_metadata_api_check     = true # no EC2 metadata
    skip_region_validation      = true
    skip_s3_checksum            = true # store may not support newer checksums

    use_lockfile = true
  }
}
```

```bash
export AWS_ACCESS_KEY_ID='course-demo-key'
export AWS_SECRET_ACCESS_KEY='course-demo-secret-not-real'
tofu init
```

Older tutorials use `endpoint` and `force_path_style`. Both are deprecated: use `endpoints = { s3 = ... }` and `use_path_style` instead.

[`examples/s3-compatible/README.md`](examples/s3-compatible/README.md) runs SeaweedFS with rootless podman and a named volume, creates the bucket, and walks through workspaces and locking. The course uses SeaweedFS because MinIO no longer publishes its free community container images.

[↑ Back to TOC](#table-of-contents)

---

## Partial Configuration and Credentials

Leave secrets and per-environment values out of the backend block, and supply them at `init`:

```hcl
# versions.tf (committed)
terraform {
  backend "http" {
    username = "tofu"
  }
}
```

```hcl
# http.hcl (one per environment; you can commit it if it holds no secrets)
address        = "http://127.0.0.1:8080/state/partial"
lock_address   = "http://127.0.0.1:8080/state/partial"
unlock_address = "http://127.0.0.1:8080/state/partial"
```

```bash
export TF_HTTP_PASSWORD='...'      # the secret comes from the environment
tofu init -backend-config=http.hcl
```

In CI, setting `TF_CLI_ARGS_init="-backend-config=http.hcl"` adds the flag to every `tofu init`.

> **Warning: `-backend-config` values are saved in clear text.** `tofu init` writes the merged backend configuration to `.terraform/terraform.tfstate`. After `tofu init -backend-config=password=...`, that file contains `"password":"course-demo-password-not-secret"` (verified on 1.13.12). A password from `TF_HTTP_PASSWORD` isn't written there (the file shows `"password": null`). Pass secrets through environment variables and keep `.terraform/` out of git. Don't put secrets on the command line either: your shell history keeps them.

[↑ Back to TOC](#table-of-contents)

---

## `tofu init` Backend Flags and Lock Handling

| Command | What it does | Use it when |
|---|---|---|
| `tofu init` | Initializes the directory. If the backend changed and state exists, asks whether to copy the state | Normal use |
| `tofu init -migrate-state` | Copies state from the previous backend to the new one, after asking | You moved state to a new location |
| `tofu init -migrate-state -force-copy` | Same, but answers "yes" for you | Scripted migrations |
| `tofu init -reconfigure` | Uses the new backend settings and **ignores** the old ones. Nothing is copied | You are switching to a different state that already exists (another environment), or changing settings that don't move state (credentials, locking options) |
| `tofu init -backend=false` | Installs providers and modules without touching the backend | `tofu validate`, linting, CI jobs without state access |
| `tofu init -backend-config=FILE` or `KEY=VALUE` | Adds partial configuration | See above |
| `tofu plan -lock-timeout=60s` | Retries the lock for up to 60 seconds instead of failing at once | Busy shared state, CI |
| `tofu plan -lock=false` | Runs without a lock | Read-only runs only. Never `apply` shared state this way |
| `tofu force-unlock LOCK_ID` | Removes a stuck lock | Only when the run that held it is definitely gone (for example, a crashed CI job) |

The most common mistake is mixing up `-migrate-state` and `-reconfigure`. If you move state and then run `-reconfigure`, init seems to work, but OpenTofu now sees an empty state and plans to create everything again.

A non-interactive `tofu init -migrate-state` without `-force-copy` fails with `Can't ask approval for state migration when interactive input is disabled`.

[↑ Back to TOC](#table-of-contents)

---

## Backend Migration

```mermaid
flowchart TD
    A["Back up: tofu state pull > backup.tfstate"] --> B[Stop other runs and CI jobs for this state]
    B --> C[Edit the backend block]
    C --> D[tofu init -migrate-state]
    D --> E{tofu plan}
    E -->|No changes| F[Done. Remove the old state after a grace period]
    E -->|Wants to create everything| G["Wrong state, or -reconfigure was used:<br/>restore from the backup"]
```

This is a real migration of the producer example, from `terraform.tfstate` to `state/producer.tfstate`:

```bash
cd examples/producer
tofu state pull > /tmp/producer-backup.tfstate
# edit versions.tf: path = "state/producer.tfstate"
tofu plan
# Error: Backend initialization required: please run "tofu init"
# Reason: Backend configuration block has changed
tofu init -migrate-state          # answer "yes"
tofu plan
# No changes. Your infrastructure matches the configuration.
```

The same steps move state from `local` to `http`, `s3` or any other backend. Keep these points in mind:

- The `local` backend **copies** the state. The old `terraform.tfstate` stays where it was; delete it yourself once the new location works.
- Configurations that read this state with `terraform_remote_state` must be updated too.
- Adding an explicit backend block where there was none is also a migration. `tofu plan` reports `Initial configuration of the requested backend "local"`.
- Before you finish, check that:
  - you have a backup;
  - nobody else is running OpenTofu against this state;
  - the new backend's credentials work;
  - `tofu state list` matches the backup;
  - `tofu plan` shows no changes.

[↑ Back to TOC](#table-of-contents)

---

## Sharing Data Between Configurations

Large setups are split into several root modules, often called "stacks": network, database, application. The application then needs values that the network stack created.

```mermaid
flowchart LR
    P["producer/ (e.g. network)<br/>outputs: app_name, settings"] -->|tofu apply writes| S[(producer state)]
    S -->|terraform_remote_state reads outputs| C["consumer/ (e.g. app)"]
```

### `terraform_remote_state`

```hcl
# examples/consumer/main.tf
data "terraform_remote_state" "producer" {
  backend = "local"
  config = {
    path = "${path.module}/../producer/terraform.tfstate"
  }

  # Used when an output is missing from the producer's state
  defaults = {
    app_name = "producer-not-applied-yet"
  }
}

locals {
  producer = data.terraform_remote_state.producer.outputs
}
```

- `backend` and `config` take the same settings as the producer's backend block. With the http backend, the password comes from `TF_HTTP_PASSWORD`, just as for the backend itself.
- You can read only the producer's **outputs**, and only its root-module outputs.
- `workspace = "prod"` reads another workspace's state.
- `defaults` fills in missing outputs. It doesn't help if the state doesn't exist at all: you get `Unable to find remote state ... No stored state was found for the given workspace in the given backend.` Apply the producer first.
- The consumer needs **read access to the whole state**, including every secret in it. If the producer's state is encrypted, the consumer also needs the key (see [Module 15](../15-security-and-policy/15-security-and-policy.md)).

### Alternatives

| Option | How it works | Trade-off |
|---|---|---|
| `terraform_remote_state` | Reads the producer's outputs from its state | Simple, but the consumer needs read access to the full state and is tightly coupled to the producer's backend |
| Provider data sources | Looks the object up directly, for example `data "aws_vpc"` with a tag filter | No state access. The producer must tag or name things predictably |
| Shared parameter store | The producer writes values to SSM Parameter Store, Consul KV or Vault/OpenBao, and the consumer reads them | A clean contract with fine-grained access, at the cost of one more system |
| Outputs module (a contract) | A small module (for example `modules/network-outputs`) hides how the values are found, and consumers call that module | Consumers don't care whether it uses remote state or data sources, so you can change the source later |
| Pass values in CI | The pipeline runs `tofu output -json` on the producer and passes the values to the consumer as `-var` | Explicit, but needs pipeline glue |

[↑ Back to TOC](#table-of-contents)

---

## State Encryption Basics (OpenTofu 1.7+)

State holds secrets in clear text: generated passwords, private keys, connection strings. Backend encryption (S3 server-side encryption, disk encryption) protects the stored bytes, but anyone who can read the object can still read the secrets. OpenTofu can encrypt the state and plan files **on the client**, before they reach the backend. Terraform doesn't have this feature.

You configure encryption in an `encryption` block inside `terraform {}`. It has three parts:

- **`key_provider`**: where the key comes from (`pbkdf2` passphrase, `aws_kms`, `gcp_kms`, `openbao`, `external`).
- **`method`**: how data is encrypted (`aes_gcm`), plus `unencrypted`, which you need for migrations.
- **`state` / `plan`**: which method to use, an optional `fallback` for reading older data, and `enforced`.

### Encrypting Existing State

If a configuration already has plain state, you can't switch straight to enforced encryption, because OpenTofu would then refuse to read the old state. Migrate in two steps.

**Step 1: encrypt new writes, but still read plain state.** This is [`examples/encryption`](examples/encryption):

```hcl
terraform {
  encryption {
    # Must be declared, because the fallback refers to it.
    method "unencrypted" "migrate" {}

    key_provider "pbkdf2" "main" {
      passphrase = var.passphrase # 16+ characters
    }

    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }

    state {
      method = method.aes_gcm.main
      fallback {
        method = method.unencrypted.migrate
      }
    }

    plan {
      method = method.aes_gcm.main
      fallback {
        method = method.unencrypted.migrate
      }
    }
  }
}
```

```bash
export TF_VAR_passphrase='pick-a-passphrase-of-16+-chars'
tofu init          # needs the passphrase too
tofu apply         # rewrites the state encrypted, even when the plan has no changes
jq 'keys' terraform.tfstate
# ["encrypted_data","encryption_version","lineage","meta","serial"]
```

An encrypted state file is still **JSON**. `encrypted_data` holds the ciphertext, and `meta` holds the key provider's salt and parameters, not the key.

**Step 2: enforce encryption.** Remove the `unencrypted` method and the fallbacks, and set `enforced = true`:

```hcl
    state {
      method   = method.aes_gcm.main
      enforced = true
    }
    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
```

With `enforced = true`, OpenTofu refuses to write unencrypted state or plans. If you keep the `unencrypted` fallback and also set `enforced = true`, you get an error: `Unencrypted method is forbidden ... Unable to use unencrypted method since the enforced flag is set.`

### What Goes Wrong

These are real errors from OpenTofu 1.13.12:

| Situation | Error |
|---|---|
| Passphrase shorter than 16 characters | `passphrase is too short (minimum 16 characters)` |
| Wrong passphrase | `decryption failed for all provided methods ... cipher: message authentication failed` |
| No passphrase at `tofu init` | `Unable to compute static value ... encryption.key_provider.pbkdf2.main depends on var.passphrase which is not available` |
| `fallback` refers to a method that wasn't declared | `Reference to undeclared encryption method ... There is no method "unencrypted" "migrate" block declared in the encryption block.` |

> **Lose the key and you lose the state.** There is no way to recover it. Keep the passphrase in a secret manager and supply it as `TF_VAR_passphrase`. The `.course-check.tfvars` files in this module hold **fake** passphrases for the course's automated checks. Never keep a real passphrase in a file.

### Turning Encryption Off Again

Make `unencrypted` the primary method and the old method the fallback, and apply once. Then you can remove the `encryption` block:

```hcl
method "unencrypted" "plain" {}

state {
  method = method.unencrypted.plain
  fallback {
    method = method.aes_gcm.main
  }
}
```

### Going Further

`pbkdf2` with a passphrase is the simplest key provider, and it is fine if you store the passphrase properly. In production, a managed key is usually the better choice:

| Key provider | Where the key comes from |
|---|---|
| `pbkdf2` | A passphrase (16+ characters) |
| `aws_kms` | AWS KMS |
| `gcp_kms` | Google Cloud KMS |
| `openbao` | OpenBao's transit engine (OpenBao is the open-source fork of HashiCorp Vault) |
| `external` (1.10+) | An external program you provide |

[Module 15 — Security and Policy](../15-security-and-policy/15-security-and-policy.md) covers the advanced topics:

- key rotation
- configuring encryption through `TF_ENCRYPTION`
- reading encrypted state with `terraform_remote_state` (`remote_state_data_sources`)
- KMS setups

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/). Each has a README with the commands and the expected output.

### Exercise 1: Move State to a New Location

1. Create a directory with a small configuration and **no backend block**, for example a `local_file` that writes `output/inventory.txt`. Run `tofu init` and `tofu apply`.
2. Look at the files: `terraform.tfstate` is in the working directory.
3. Add `backend "local" { path = "state/inventory.tfstate" }` to the `terraform` block.
4. Run `tofu plan` and read the error. Then run `tofu init -migrate-state` and answer `yes`.
5. Confirm that `tofu plan` shows `No changes.` and that `state/inventory.tfstate` exists. Is the old `terraform.tfstate` still there?
6. Bonus: what would `tofu init -reconfigure` have done in step 4?

### Exercise 2: Producer and Consumer on the HTTP Backend

1. Start the demo state server as described in [`examples/http-backend/README.md`](examples/http-backend/README.md).
2. Copy `examples/producer` and `examples/consumer` to a scratch directory. Apply the producer with its local backend.
3. Change the producer's backend to `http`, with the address `http://127.0.0.1:8080/state/producer` and the same lock and unlock addresses. Set `TF_HTTP_PASSWORD` and migrate the state.
4. Check the server's log for the `LOCK`, `POST` and `UNLOCK` requests.
5. Change the consumer's `terraform_remote_state` to read from the http backend, then apply the consumer. Its output should show the producer's `app_name`.
6. Unset `TF_HTTP_PASSWORD` and run `tofu plan` in the consumer. What happens?

### Exercise 3: Encrypt Existing State

1. Create a configuration with a `random_password` resource. Apply it **without** encryption, and find the password in clear text in `terraform.tfstate`.
2. Add an `encryption` block with a `pbkdf2` key provider, an `aes_gcm` method and the `unencrypted` fallback. Apply, then check the state file's keys with `jq 'keys'`.
3. Remove the fallback, set `enforced = true` for state and plan, and confirm that `tofu plan` shows no changes.
4. Run `tofu plan` once with a wrong passphrase and once with no passphrase. Write down both errors.
5. Bonus: decrypt the state again, with `unencrypted` as the primary method and `aes_gcm` as the fallback.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. What two jobs does a backend do?

<details><summary>Answer</summary>

It stores the state, and it locks the state so that two runs can't write it at the same time.

</details>

2. You moved state to a new backend and ran `tofu init -reconfigure` instead of `tofu init -migrate-state`. What does the next `tofu plan` show, and why?

<details><summary>Answer</summary>

It plans to create everything. `-reconfigure` switches to the new backend without copying the old state, so the new location is empty. Run `tofu init -migrate-state` instead, or restore the backup.

</details>

3. How does `use_lockfile = true` lock state in the S3 backend, and which permissions does it need?

<details><summary>Answer</summary>

It writes a `<key>.tflock` object next to the state with a conditional `PutObject`. A second writer gets `412 PreconditionFailed`. The identity needs `s3:GetObject`, `s3:PutObject` and `s3:DeleteObject` on the state and on the `.tflock` object, plus `s3:ListBucket` on the bucket. It needs OpenTofu 1.10 or later, and no DynamoDB table.

</details>

4. What are the `http` backend's default methods for locking, unlocking and writing state? Does it support workspaces?

<details><summary>Answer</summary>

`LOCK`, `UNLOCK` and `POST`. It only locks if `lock_address` is set. It doesn't support workspaces.

</details>

5. Can a backend block use a variable? What are the rules?

<details><summary>Answer</summary>

Yes, since OpenTofu 1.8 (early evaluation). The value must be known at `tofu init`, so it can come from variables and locals but not from resources or data sources. Pass the same value to `init` and to `plan`/`apply`. Variable validation doesn't run during `init`.

</details>

6. Why is `tofu init -backend-config="password=..."` a bad way to pass a secret?

<details><summary>Answer</summary>

The value is written in clear text to `.terraform/terraform.tfstate`, and it stays in your shell history. Use the backend's environment variable instead (`TF_HTTP_PASSWORD`, `AWS_SECRET_ACCESS_KEY`, …).

</details>

7. You want to encrypt state that already exists unencrypted. Why can't you start with `enforced = true`, and what do you do instead?

<details><summary>Answer</summary>

OpenTofu must read the existing plain state, and `enforced` forbids the `unencrypted` method. First declare `method "unencrypted" "migrate" {}`, use it as a `fallback`, and apply once. Then remove the fallback and set `enforced = true`.

</details>

8. Name two alternatives to `terraform_remote_state` and one reason to prefer them.

<details><summary>Answer</summary>

Any two of these: provider data sources that look the object up directly; a shared parameter store (SSM, Consul, OpenBao); an outputs module that hides the lookup; passing `tofu output -json` values in CI. They don't give the consumer read access to the producer's whole state, secrets included, and they reduce coupling to the producer's backend.

</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [Backend configuration](https://opentofu.org/docs/language/settings/backends/configuration/): partial configuration, variables in backends
- [S3 backend](https://opentofu.org/docs/language/settings/backends/s3/): `use_lockfile`, S3-compatible settings, IAM
- [HTTP backend](https://opentofu.org/docs/language/settings/backends/http/): protocol and settings
- [State and plan encryption](https://opentofu.org/docs/language/state/encryption/): key providers, methods, `fallback`, `enforced`
- [The `terraform_remote_state` data source](https://opentofu.org/docs/language/state/remote-state-data/)
- [`tofu init`](https://opentofu.org/docs/cli/commands/init/): `-migrate-state`, `-reconfigure`, `-backend-config`
- [SeaweedFS](https://github.com/seaweedfs/seaweedfs): the S3-compatible store used in the lab

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key takeaway |
|---|---|
| Backend | Stores state and locks it |
| Local backend | `terraform.tfstate`, with the lock file `.terraform.tfstate.lock.info`. Only safe on one machine |
| Choosing a backend | Check locking, versioning, access control and workspace support. `http` has no workspaces |
| S3 backend | `use_lockfile = true` (1.10+) locks with `<key>.tflock`. DynamoDB still works but isn't needed |
| S3-compatible stores | `endpoints`, `use_path_style` and the `skip_*` settings, with credentials from environment variables |
| HTTP backend | `GET`/`POST`/`LOCK`/`UNLOCK`, with the password in `TF_HTTP_PASSWORD` |
| Early evaluation | Variables in backend blocks since 1.8. Use the same value at `init` and `plan` |
| Partial configuration | `-backend-config` files. Secrets come from environment variables, not flags, because flags are cached in `.terraform/` |
| Migration | Back up, run `tofu init -migrate-state`, and check that `tofu plan` shows no changes. `-reconfigure` doesn't copy state |
| Remote state | `terraform_remote_state` reads outputs and needs read access to the whole state. Consider the alternatives |
| Encryption | Client-side, 1.7+. Migrate with an `unencrypted` fallback, then set `enforced = true`. Lose the key and you lose the state |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 10 — CI/CD Integration](../10-cicd-integration/10-cicd-integration.md)**

Run OpenTofu in pipelines: plan on pull requests, apply on merge, get credentials from OIDC, and detect drift.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
