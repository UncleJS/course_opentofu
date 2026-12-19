<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 15 — Security & Policy as Code

[![Module](https://img.shields.io/badge/module-15%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Advanced-red?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-150%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [A Threat Model for Infrastructure as Code](#a-threat-model-for-infrastructure-as-code)
  - [Where secrets end up](#where-secrets-end-up)
  - [Controls covered in this module](#controls-covered-in-this-module)
- [State and Plan Encryption in Depth](#state-and-plan-encryption-in-depth)
  - [The building blocks](#the-building-blocks)
  - [Key providers](#key-providers)
  - [Methods](#methods)
  - [`state`, `plan` and `remote_state_data_sources`](#state-plan-and-remote_state_data_sources)
  - [`enforced` and `fallback`](#enforced-and-fallback)
  - [`TF_ENCRYPTION`: keeping keys out of the code](#tf_encryption-keeping-keys-out-of-the-code)
  - [Walkthrough: migrate in, rotate, migrate out](#walkthrough-migrate-in-rotate-migrate-out)
  - [What encrypted state looks like](#what-encrypted-state-looks-like)
  - [External key provider and `chain`](#external-key-provider-and-chain)
  - [Cloud KMS key providers](#cloud-kms-key-providers)
  - [`encrypted_metadata_alias`](#encrypted_metadata_alias)
  - [Limits and caveats](#limits-and-caveats)
- [Ephemeral Values and Write-Only Attributes](#ephemeral-values-and-write-only-attributes)
  - [Where ephemeral values may go](#where-ephemeral-values-may-go)
  - [Runnable demo: sensitive vs ephemeral](#runnable-demo-sensitive-vs-ephemeral)
  - [What the errors look like](#what-the-errors-look-like)
  - [Ephemeral variables and saved plans](#ephemeral-variables-and-saved-plans)
  - [Write-only attributes with real providers](#write-only-attributes-with-real-providers)
- [Sensitive vs Ephemeral vs Encryption](#sensitive-vs-ephemeral-vs-encryption)
- [Policy as Code](#policy-as-code)
  - [Why test the plan, not the code](#why-test-the-plan-not-the-code)
  - [The plan JSON in one minute](#the-plan-json-in-one-minute)
  - [Writing Rego policies](#writing-rego-policies)
  - [Unit-testing policies with `conftest verify`](#unit-testing-policies-with-conftest-verify)
  - [Running the policies on a real plan](#running-the-policies-on-a-real-plan)
  - [Other scanners](#other-scanners)
  - [Wiring policy into CI](#wiring-policy-into-ci)
- [Supply-Chain Security](#supply-chain-security)
  - [Provider signatures and the registry](#provider-signatures-and-the-registry)
  - [The lock file: `h1:` and `zh:` hashes](#the-lock-file-h1-and-zh-hashes)
  - [Provider installation methods](#provider-installation-methods)
  - [Walkthrough: an air-gapped install](#walkthrough-an-air-gapped-install)
  - [OCI registry mirrors](#oci-registry-mirrors)
  - [Pinning and update bots](#pinning-and-update-bots)
- [Hardening CI](#hardening-ci)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Encrypt an existing state with `TF_ENCRYPTION`](#exercise-1--easy-encrypt-an-existing-state-with-tf_encryption)
  - [Exercise 2 — Medium: Your own policies, with tests](#exercise-2--medium-your-own-policies-with-tests)
  - [Exercise 3 — Hard: A hardened pipeline](#exercise-3--hard-a-hardened-pipeline)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Earlier modules introduced the pieces one at a time: `sensitive` and `ephemeral` in [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md), basic state encryption in [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md), the lock file in [Module 02](../02-installation/02-installation.md#terraformlockhcl--the-lock-file), OIDC and scanners in [Module 10](../10-cicd-integration/10-cicd-integration.md#credentials-and-oidc). This module puts them together into a security model. It covers what an attacker can get from an OpenTofu project, and which control stops each attack.

### Learning objectives

By the end of this module you will be able to:

- Name the places where secrets leak in an IaC workflow (state, saved plans, plan JSON, logs, CI artefacts) and the control for each
- Configure state and plan encryption with every key provider type, including `enforced`, `fallback`, `TF_ENCRYPTION` and `remote_state_data_sources`
- Migrate a project into encryption, rotate its key, and migrate out again without losing state
- Write an external key provider and chain it into `pbkdf2` (1.10+)
- Keep secrets out of state with ephemeral variables, ephemeral resources and write-only attributes (1.11+), and read the errors OpenTofu gives when you get it wrong
- Write Rego policies against `tofu show -json` output, unit-test them with `conftest verify`, and run them as a plan gate
- Explain how provider packages are verified, mirror providers for an air-gapped network, and lock checksums for every platform
- List the CI hardening steps that matter for OpenTofu pipelines

### Prerequisites

- Modules 01–14, especially [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md) (backends and encryption basics) and [Module 10](../10-cicd-integration/10-cicd-integration.md) (CI/CD)
- OpenTofu 1.13 and `jq`. For the policy sections, [Conftest](https://www.conftest.dev/) (it bundles OPA). The course checker image has all of them: see the [repository README](../../README.md).

Examples are in [`examples/`](examples/) (see [`examples/README.md`](examples/README.md)). Every output in this lesson was produced with OpenTofu 1.13.12, `hashicorp/local` 2.9.1, `hashicorp/random` 3.9.1 and Conftest 0.71.1 (OPA 1.21.1). Random values (passwords, salts, pet names, temporary paths) will differ on your machine.

[↑ Back to TOC](#table-of-contents)

---

## A Threat Model for Infrastructure as Code

An OpenTofu project has more attack surface than its `.tf` files. The diagram shows where an attacker can read secrets or change what gets deployed.

```mermaid
flowchart LR
    dev["Developer laptop<br/>.tf, *.tfvars, TF_VAR_*"] -->|git push| repo["Git repository"]
    repo --> ci["CI runner"]
    reg["Provider registry<br/>or mirror"] -->|tofu init| ci
    ci -->|"tofu plan -out"| planfile["Saved plan<br/>(artefact)"]
    ci -->|"tofu show -json"| planjson["Plan JSON"]
    ci -->|"read / write"| state["State backend<br/>(S3, GCS, pg, ...)"]
    ci -->|"API calls with credentials"| cloud["Cloud / platform APIs"]
    ci --> logs["CI logs"]

    a1(["Secret committed<br/>in tfvars"]) -.-> repo
    a2(["Tampered or<br/>typosquatted provider"]) -.-> reg
    a3(["Plaintext secrets<br/>in state"]) -.-> state
    a4(["Plaintext secrets<br/>in plan artefacts"]) -.-> planfile
    a4 -.-> planjson
    a5(["Long-lived,<br/>over-privileged keys"]) -.-> ci
    a6(["Secrets echoed<br/>to logs"]) -.-> logs

    classDef threat fill:#fdd,stroke:#c00,color:#600
    class a1,a2,a3,a4,a5,a6 threat
```

### Where secrets end up

| Location | What is in it | Protected by `sensitive`? |
|---|---|---|
| State file | Every attribute of every managed resource and data source, including generated passwords and private keys | **No.** Plaintext JSON unless state encryption is on |
| Saved plan (`tofu plan -out`) | Configuration, prior state and planned values | **No.** Plaintext (a zip) unless plan encryption is on |
| Plan JSON (`tofu show -json`) | All planned values; `sensitive` values appear in clear, only flagged in `*_sensitive` maps | **No.** Never encrypted: it is a derived artefact |
| `tofu state pull`, `tofu output -json` | Decrypted state and outputs | **No.** Anyone with the key gets plaintext |
| CLI output and CI logs | Plan diffs, outputs, provisioner output | **Yes.** Shown as `(sensitive value)` unless `-show-sensitive` (1.9+) is used |
| `.terraform/terraform.tfstate` | Cached backend configuration, including any credentials passed with `-backend-config` | **No** |
| `*.tfvars` in Git | Whatever someone typed into them | **No.** Keep secrets out of Git |

### Controls covered in this module

| Threat | Control | Section |
|---|---|---|
| Plaintext secrets in state and saved plans | State and plan encryption, `enforced = true` | [State and Plan Encryption](#state-and-plan-encryption-in-depth) |
| Secrets that should never be stored at all | Ephemeral values and write-only attributes | [Ephemeral Values](#ephemeral-values-and-write-only-attributes) |
| Insecure or destructive changes reaching production | Policy as code on the plan | [Policy as Code](#policy-as-code) |
| Tampered or unexpected provider binaries | Signatures, lock file hashes, mirrors | [Supply-Chain Security](#supply-chain-security) |
| Stolen CI credentials, leaked artefacts | OIDC, least privilege, protected environments | [Hardening CI](#hardening-ci) |

[↑ Back to TOC](#table-of-contents)

---

## State and Plan Encryption in Depth

OpenTofu 1.7 added client-side encryption of state and plan files. OpenTofu encrypts the data **before** it reaches the backend, so the storage (S3, a Postgres table, an HTTP server) only ever sees ciphertext. This is in addition to any server-side encryption the backend offers.

### The building blocks

Encryption is configured in `terraform { encryption { … } }` or in the `TF_ENCRYPTION` environment variable. A configuration has four kinds of block:

```mermaid
flowchart LR
    kp["key_provider<br/>where the key comes from<br/>(pbkdf2, aws_kms, gcp_kms,<br/>openbao, azure_vault, external)"] -->|keys = ...| m["method<br/>how data is encrypted<br/>(aes_gcm, external, unencrypted)"]
    m -->|method = ...| s["state { }"]
    m -->|method = ...| p["plan { }"]
    m -->|method = ...| r["remote_state_data_sources { }"]
```

| Version | Addition |
|---|---|
| 1.7 | Encryption itself: `pbkdf2`, `aws_kms`, `gcp_kms`, `openbao` key providers; `aes_gcm` and `unencrypted` methods |
| 1.8 | Variables and locals may be used in the encryption block (early evaluation) |
| 1.9 | `encrypted_metadata_alias`; changes to the encryption configuration are migrated automatically on the next write |
| 1.10 | `external` key provider and `external` method; `pbkdf2` `chain` |
| 1.11 | `azure_vault` key provider |
| 1.13 | Extra authenticated data for KMS calls: `encryption_context` (`aws_kms`), `additional_authenticated_data` (`gcp_kms`), `associated_data` (`openbao`) |

### Key providers

A key provider produces the key that a method uses.

| Key provider | Since | Key arguments | Typical use |
|---|---|---|---|
| `pbkdf2` | 1.7 | `passphrase` (≥ 16 characters) **or** `chain`; `key_length` (32), `iterations` (600 000, minimum 200 000), `salt_length` (32), `hash_function` (`sha512` or `sha256`) | Small teams, local work, CI with a passphrase secret |
| `aws_kms` | 1.7 | `kms_key_id`, `key_spec` (`AES_256`), `region`, `encryption_context` (1.13); authentication as for the S3 backend | AWS |
| `gcp_kms` | 1.7 | `kms_encryption_key`, `key_length`, `additional_authenticated_data` (1.13, base64); authentication as for the GCS backend | Google Cloud |
| `openbao` | 1.7 | `key_name`, `address` (or `BAO_ADDR`), `token` (or `BAO_TOKEN`), `transit_engine_path` (`/transit`), `key_length`, `associated_data` (1.13, base64) | OpenBao (or a compatible Vault) transit engine |
| `azure_vault` | 1.11 | `vault_uri`, `vault_key_name`, `key_length`, `symmetric` (HSM only); always authenticates with Entra ID | Azure |
| `external` | 1.10 | `command` (a list: program plus arguments) | Anything with a CLI: a company KMS, an HSM tool, a password manager |

With the cloud KMS providers, OpenTofu asks the KMS for a fresh data key and stores the KMS-encrypted copy of that key in the state's metadata (envelope encryption). The master key never leaves the KMS, and access to the state is controlled by KMS permissions, which are logged. **Use a separate KMS key for each state file.** The OpenTofu documentation recommends this so that one leaked key or one over-broad grant exposes only one state.

### Methods

| Method | Since | Arguments | Notes |
|---|---|---|---|
| `aes_gcm` | 1.7 | `keys` (a key provider reference) | AES-GCM with a 16, 24 or 32-byte key. Use this. |
| `external` | 1.10 | `encrypt_command`, `decrypt_command`, optional `keys` | Your own program does the encryption (stdin/stdout protocol) |
| `unencrypted` | 1.7 | none | Exists only for migrations into and out of encryption. OpenTofu warns whenever it is configured. |

### `state`, `plan` and `remote_state_data_sources`

```hcl
terraform {
  encryption {
    # ... key_provider and method blocks ...

    state {
      method   = method.aes_gcm.main # local state, remote state, backups
      enforced = true
    }

    plan {
      method   = method.aes_gcm.main # files written by tofu plan -out
      enforced = true
    }

    # How to read the state of OTHER projects via terraform_remote_state.
    remote_state_data_sources {
      default {
        method = method.aes_gcm.shared
      }
      remote_state_data_source "network" { # data "terraform_remote_state" "network"
        method = method.aes_gcm.network_team
      }
    }
  }
}
```

- `state` covers the state file wherever the backend stores it, including the local `terraform.tfstate.backup`.
- `plan` covers saved plan files only. Nothing writes the JSON from `tofu show -json` to disk unless you redirect it, and it is **always** plaintext.
- `remote_state_data_sources` is needed only when you read another project's encrypted state. Name the data source as `network`, `module.foo.network` or `module.foo.network[0]`.

### `enforced` and `fallback`

`fallback` names a second method that OpenTofu tries when **reading** with the primary method fails. Writes always use the primary method. This is how every migration and rotation works: the old method stays as the fallback for one write, then you remove it.

`enforced = true` refuses to **write** unencrypted data. It does not decide what can be read: that is `method` plus `fallback`. It protects against someone (or a merged `TF_ENCRYPTION`) switching the method to `unencrypted`. With `enforced = true` and an unencrypted primary method, OpenTofu stops:

```text
Error: Unencrypted method is forbidden

  on enc.tf line 2, in terraform:
   2:   encryption {

Unable to use unencrypted method since the enforced flag is set.


Warning: Unencrypted method configured

  on enc.tf line 2, in terraform:
   2:   encryption {

Method unencrypted is present in configuration. This is a security risk and
should only be enabled during migrations.
```

### `TF_ENCRYPTION`: keeping keys out of the code

`TF_ENCRYPTION` holds the same blocks as `terraform { encryption { } }`, without the two wrapper blocks. When both are present, OpenTofu **merges** them, and the environment wins for blocks with the same type and name. Two common patterns:

1. **Everything in the environment.** The code has no encryption block at all, and the CI job sets `TF_ENCRYPTION` from its secret store. Developers without the secret can't read the state. Add `enforced = true` in the environment configuration, because nothing in the code will catch a mistake.
2. **Structure in code, secret in the environment.** The code declares the methods and `state`/`plan` blocks, and the passphrase comes from a variable (early evaluation, 1.8+): `passphrase = var.state_passphrase`, set with `TF_VAR_state_passphrase`. That is what [`examples/encryption/encryption.tf`](examples/encryption/encryption.tf) does.

```bash
export TF_ENCRYPTION='
key_provider "pbkdf2" "main" {
  passphrase = "course-demo-passphrase-NOT-A-SECRET"
}
method "aes_gcm" "main" {
  keys = key_provider.pbkdf2.main
}
state {
  method   = method.aes_gcm.main
  enforced = true
}
plan {
  method   = method.aes_gcm.main
  enforced = true
}'
tofu plan
```

> **Lose the key, lose the state.** Without the key there is no recovery: no backdoor, no reset. Store passphrases and KMS key policies as carefully as the infrastructure they protect, and test a restore from backup with the key before you depend on it.

### Walkthrough: migrate in, rotate, migrate out

[`examples/encryption/encryption-walkthrough.sh`](examples/encryption/encryption-walkthrough.sh) runs the whole life cycle on a scratch copy of [`examples/encryption/`](examples/encryption/) and prints the real state after each phase. Run it with `./encryption-walkthrough.sh` (add `-k` to keep the scratch directory). The configuration has a `random_password` (sensitive) and a `local_file`.

**Phase 1: no encryption.** The password is marked sensitive, but it sits in the state file in clear:

```text
=== 1. plaintext state ===
Outputs:

password_length = 24
--- terraform.tfstate (top-level keys) ---
["check_results","lineage","outputs","resources","serial","terraform_version","version"]
password in state file: oWHMc4O8Q7Oh6hDM0UxvT1EX
```

**Phase 2: migrate in.** Declare an `unencrypted` method only so that it can be the fallback, point `state` and `plan` at the new method, and run `tofu apply`:

```hcl
terraform {
  encryption {
    key_provider "pbkdf2" "v1" {
      passphrase = var.state_passphrase
    }
    method "aes_gcm" "v1" {
      keys = key_provider.pbkdf2.v1
    }
    # Declared only so it can be named in the fallback below.
    method "unencrypted" "migrate" {}

    state {
      method = method.aes_gcm.v1
      fallback {
        method = method.unencrypted.migrate
      }
    }
    plan {
      method = method.aes_gcm.v1
      fallback {
        method = method.unencrypted.migrate
      }
    }
  }
}
```

```text
=== 2. migrate in (fallback = unencrypted) ===
Outputs:

password_length = 24
--- terraform.tfstate (top-level keys) ---
["encrypted_data","encryption_version","lineage","meta","serial"]
{"serial":1,"lineage":"08456050-fa5d-c401-787f-469df678b359","meta":{"key_provider.pbkdf2.v1":"eyJzYWx0IjoiTERIR3NRSDVUV1hnSm80N1dYVWJyOE9ocS9lcnlnQ1ZWcWta..."},"encrypted_data":"VLuVdatNDlEXRFMujdWh5htjMn1KCMm/OhARHmVB...","encryption_version":"v0"}
```

**Phase 3: enforce.** Remove the `unencrypted` method and the fallback, and set `enforced = true`. This is the steady state in [`examples/encryption/encryption.tf`](examples/encryption/encryption.tf). Note what encryption does **not** protect: anyone who holds the key can still pull plaintext.

```text
=== 3. enforce (no fallback, enforced = true) ===
No changes. Your infrastructure matches the configuration.
--- tofu state pull still prints plaintext to whoever has the key ---
pulled password: oWHMc4O8Q7Oh6hDM0UxvT1EX
--- saved plan file is encrypted too ---
["encrypted_data","encryption_version","meta"]
```

**Phase 4: rotate.** Add the new key provider and method under **new names**, make them primary, and keep the old pair as the fallback. Run `tofu apply`, which rewrites the state with the new key, then delete the old pair:

```hcl
    key_provider "pbkdf2" "v2" {
      passphrase = var.state_passphrase      # the new passphrase
    }
    key_provider "pbkdf2" "v1" {
      passphrase = var.old_state_passphrase  # needed for one more read
    }
    method "aes_gcm" "v2" {
      keys = key_provider.pbkdf2.v2
    }
    method "aes_gcm" "v1" {
      keys = key_provider.pbkdf2.v1
    }
    state {
      method   = method.aes_gcm.v2
      enforced = true
      fallback {
        method = method.aes_gcm.v1
      }
    }
    # plan { ... } the same
```

```text
=== 4. rotate the passphrase (old key as fallback) ===
Outputs:

password_length = 24
serial before: 1, after: 1
--- terraform.tfstate (top-level keys) ---
["encrypted_data","encryption_version","lineage","meta","serial"]
{"serial":1,"lineage":"08456050-fa5d-c401-787f-469df678b359","meta":{"key_provider.pbkdf2.v2":"eyJzYWx0IjoiYWdjL3Bkck80QUw5dDRnTWY0VFlwMSt5dVFtdVFiVVM5TGVa..."},"encrypted_data":"977mCk/LO6BAT1uU/RVU6n1lt5EUmWZO+/igUXr8...","encryption_version":"v0"}
--- old key removed; only the new passphrase is needed now ---
No changes. Your infrastructure matches the configuration.
```

The metadata key changed from `key_provider.pbkdf2.v1` to `key_provider.pbkdf2.v2`. The serial did not change, because the content is the same; only the encryption changed. That is also why you must not simply **rename** a key provider or method: the metadata is stored under the old name, and OpenTofu would no longer find it. Rename through a fallback, or use [`encrypted_metadata_alias`](#encrypted_metadata_alias).

Remote backends store several states (one per workspace). The rotation rewrites only the state of the workspace you apply in, so repeat it in each workspace before removing the old key.

**Phase 5: the same configuration from `TF_ENCRYPTION`.** The script deletes `encryption.tf` and the variables and passes everything through the environment:

```text
=== 5. the same configuration from TF_ENCRYPTION ===
No changes. Your infrastructure matches the configuration.
```

**Phase 6: wrong key.** Every operation that reads the state fails. The message comes from the backup step, the first point that needs the decrypted state. The script prints only the first lines; the full message is:

```text
Acquiring state lock. This may take a few moments...

Error: Error acquiring the state lock

Error message: failed to write backup file: decryption failed for all
provided methods
attempted decryption failed for state: decryption failed: cipher: message
authentication failed
```

**Phase 7: migrate out.** The reverse of phase 2: keep the current method as the fallback, make `unencrypted` primary, set `enforced = false`, and apply. Afterwards remove the whole encryption configuration.

```hcl
method "unencrypted" "migrate" {}
state {
  method   = method.unencrypted.migrate
  enforced = false
  fallback {
    method = method.aes_gcm.v2
  }
}
```

```text
=== 7. migrate out (back to plaintext) ===
Outputs:

password_length = 24
--- terraform.tfstate (top-level keys) ---
["check_results","lineage","outputs","resources","serial","terraform_version","version"]
password in state file: oWHMc4O8Q7Oh6hDM0UxvT1EX
```

### What encrypted state looks like

Encrypted state is still **JSON**, not a binary blob. Only the payload is opaque:

| Field | Meaning |
|---|---|
| `serial`, `lineage` | Copied in clear so that backends and locking still work |
| `meta` | One entry per key provider, base64 JSON. For `pbkdf2` it holds the salt and parameters, never the passphrase. For KMS providers it holds the encrypted data key. |
| `encrypted_data` | The AES-GCM ciphertext of the normal state JSON |
| `encryption_version` | Format version (`v0`) |

Decoding a `pbkdf2` metadata entry shows the defaults:

```json
{"salt":"ralKi1k72PNaLpwouC9lUAKyxe9o+YN1oEELkYaLt8A=","iterations":600000,"hash_function":"sha512","key_length":32}
```

### External key provider and `chain`

The `external` key provider (1.10+) runs a program that prints a key, so you can use any secret store that has a CLI. The protocol (version 1) has three steps:

1. The program prints a header line: `{"magic":"OpenTofu-External-Key-Provider","version":1}`.
2. OpenTofu writes to its stdin: `null` when it only needs a key to encrypt, or `{"external_data": {…}}` (the metadata the program returned last time) when it needs to decrypt.
3. The program prints `{"keys": {"encryption_key": "<base64>", "decryption_key": "<base64>"}, "meta": {"external_data": {…}}}`. `decryption_key` is present only when there was input metadata.

[`examples/external-key/`](examples/external-key/) has a toy implementation, [`key-program.sh`](examples/external-key/key-program.sh). It derives a key from a seed and a key id, and stores the key id (never the key) in the metadata. Rotating is just a new key id. Its output is then **chained** into `pbkdf2`, which stretches it into the AES key:

```hcl
terraform {
  encryption {
    # 1. An external program supplies the key material (protocol v1).
    key_provider "external" "kms_cli" {
      command = ["./key-program.sh"]
    }

    # 2. pbkdf2 takes that output as its passphrase (chain, 1.10+).
    key_provider "pbkdf2" "stretched" {
      chain = key_provider.external.kms_cli
    }

    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.stretched
    }

    state {
      method   = method.aes_gcm.main
      enforced = true
    }

    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
  }
}
```

Run it from `examples/external-key/` with `tofu init && tofu apply`, then try a rotation with `COURSE_KEY_ID=k2 tofu apply`. Real output:

```text
$ echo '{"external_data":{"key_id":"k1"}}' | ./key-program.sh
{"magic":"OpenTofu-External-Key-Provider","version":1}
{"keys":{"encryption_key":"pJxhdld2hWEQuj7Rrq8bi14lH2UGFuzCMyr7hFE6RV0=","decryption_key":"pJxhdld2hWEQuj7Rrq8bi14lH2UGFuzCMyr7hFE6RV0="},"meta":{"external_data":{"key_id":"k1"}}}

$ jq -c .meta terraform.tfstate        # after COURSE_KEY_ID=k2 tofu apply
{"key_provider.external.kms_cli":"eyJleHRlcm5hbF9kYXRhIjp7ImtleV9pZCI6ImsyIn19","key_provider.pbkdf2.stretched":"eyJzYWx0IjoiRXFDRzVlV1N0ZjMwOGRyeTdoVENwVlRibEV0WUJPWGN2VThlOU0yMkZUYz0iLCJpdGVyYXRpb25zIjo2MDAwMDAsImhhc2hfZnVuY3Rpb24iOiJzaGE1MTIiLCJrZXlfbGVuZ3RoIjozMn0="}
```

The first metadata entry decodes to `{"external_data":{"key_id":"k2"}}`. The program got `k1` back as input, so it could decrypt with the old key and encrypt with the new one in the same run. With a different `COURSE_KEY_SEED`, decryption fails with the same `cipher: message authentication failed` error as in phase 6.

### Cloud KMS key providers

These snippets need cloud credentials, so they are not runnable here. Their arguments were checked with OpenTofu 1.13.12: `tofu plan` accepted every argument (a misspelt one fails with "Unsupported argument") and stopped only when it tried to authenticate.

```hcl
terraform {
  encryption {
    key_provider "aws_kms" "prod" {
      kms_key_id = "alias/tofu-state-billing-prod"
      region     = "eu-west-1"
      key_spec   = "AES_256"
      encryption_context = { # 1.13+: bound to every GenerateDataKey/Decrypt call
        stack = "billing-prod"
      }
    }

    key_provider "gcp_kms" "prod" {
      kms_encryption_key            = "projects/acme/locations/europe-west1/keyRings/tofu/cryptoKeys/state"
      key_length                    = 32
      additional_authenticated_data = "YmlsbGluZy1wcm9k" # 1.13+, base64
    }

    key_provider "openbao" "prod" {
      address         = "https://bao.example.internal:8200" # or BAO_ADDR
      key_name        = "tofu-state"                        # token from BAO_TOKEN
      associated_data = "YmlsbGluZy1wcm9k"                  # 1.13+, base64
    }

    key_provider "azure_vault" "prod" { # 1.11+
      vault_uri      = "https://acme-tofu.vault.azure.net"
      vault_key_name = "tofu-state"
      key_length     = 32
    }

    method "aes_gcm" "prod" {
      keys = key_provider.aws_kms.prod
    }

    state {
      method   = method.aes_gcm.prod
      enforced = true
    }
  }
}
```

Note that `tofu validate` does not check the contents of the encryption block; only commands that load the state (`plan`, `apply`) do. The 1.13 authenticated-data options bind each data key to a context. For example, the KMS key policy can allow `Decrypt` only when `encryption_context.stack` is `billing-prod`, and CloudTrail records which stack asked for a key.

### `encrypted_metadata_alias`

Since 1.9, a key provider can store its metadata under a fixed name instead of `key_provider.<type>.<name>`:

```hcl
key_provider "pbkdf2" "team_key" {
  passphrase               = var.state_passphrase
  encrypted_metadata_alias = "billing-state-key"
}
```

Use it when you want to rename a key provider without a fallback dance, or when two projects read the same state (`terraform_remote_state`) but call the key provider by different names.

### Limits and caveats

- **Plan JSON is plaintext.** `tofu show -json tfplan` decrypts the plan (it needs the key) and prints every value. Treat that output like a secret, or don't keep it at all. Policy tools need it, so produce it inside the job and delete it there. See [Running the policies](#running-the-policies-on-a-real-plan).
- **CLI commands decrypt.** `tofu state pull`, `tofu state show`, `tofu output -json` and `tofu console` work on decrypted state. Encryption protects data at rest and in transit to the backend, not from people who hold the key.
- **Saved plans in CI.** The plan artefact passed from the plan job to the apply job contains prior state and planned values. Without `plan { }` encryption that artefact is a plaintext secret store with the retention period of your CI system.
- **`-backend=false`.** Since 1.13 `tofu init -backend=false` does not try to read the local encrypted state, so `init`/`validate` jobs need no key.
- **Separate keys.** Use one key (or KMS key) per state. Encrypting everything with one passphrase means one leak exposes everything.
- **AES-GCM key saturation.** One key should not encrypt an unbounded number of messages. KMS providers create a new data key on every write, so this is a concern mainly for long-lived `pbkdf2` passphrases. It is one more reason to rotate.
- **Upgrades.** Older OpenTofu versions can't read encrypted state, and Terraform can't read it at all. Decrypt (phase 7) before going back to a tool or version without encryption support. [Module 16](../16-migrating-from-terraform/16-migrating-from-terraform.md) covers this for migrations.

[↑ Back to TOC](#table-of-contents)

---

## Ephemeral Values and Write-Only Attributes

Encryption protects secrets that are stored. Ephemeral values (OpenTofu 1.11) keep a secret from being stored at all. [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md) introduced the syntax, and [Module 12](../12-advanced-patterns/12-advanced-patterns.md#ephemeral-values-and-write-only-attributes) has a runnable write-only demo with the `tls` provider. This section covers the security rules.

### Where ephemeral values may go

An ephemeral value is a variable with `ephemeral = true`, an attribute of an `ephemeral` resource, a child-module output with `ephemeral = true`, or anything derived from one of these (a local, a string template). OpenTofu tracks that mark through expressions. These places can use it:

| Allowed | Not allowed |
|---|---|
| Other ephemeral contexts: locals, ephemeral variables, ephemeral child-module outputs, arguments of `ephemeral` resources | Arguments of managed resources (`resource` blocks), including `terraform_data.input` |
| `provider` blocks (e.g. a token fetched just in time) | Data source arguments |
| Provisioner and `connection` blocks | Root-module outputs, even with `ephemeral = true` |
| **Write-only attributes** (`*_wo`) of managed resources | `count` / `for_each` |

`ephemeralasnull(value)` returns the value with every ephemeral part replaced by `null`, so you can output the non-secret parts of a structure.

An ephemeral resource has no state. OpenTofu **opens** it in every plan and apply, can **renew** it (for leases), and **closes** it at the end of the run. In the logs you see `Opening...`, `Open complete` and `Closing...`.

### Runnable demo: sensitive vs ephemeral

[`examples/ephemeral/`](examples/ephemeral/) uses only the `local` and `random` providers:

- `random_password.stored`: a normal (sensitive) managed resource, for comparison
- `ephemeral "random_password" "one_run"`: generated in memory on every run
- `ephemeral "local_command" "vault_cli"`: runs a program and captures its stdout, standing in for `vault kv get` or `bao read`
- `module.token`: a child module whose output is `ephemeral = true`
- `terraform_data.bootstrap`: a `local-exec` provisioner that receives all of the ephemeral values as environment variables

```hcl
ephemeral "local_command" "vault_cli" {
  command   = "printf"
  arguments = ["%s", "course-demo-db-password-NOT-A-SECRET"]
}

locals {
  bootstrap_env = {
    DEPLOY_TOKEN = var.deploy_token # ephemeral = true
    DB_PASSWORD  = ephemeral.local_command.vault_cli.stdout
    ONE_RUN      = ephemeral.random_password.one_run.result
    SESSION      = module.token.session # ephemeral child-module output
  }
}

resource "terraform_data" "bootstrap" {
  provisioner "local-exec" {
    command     = "for v in DEPLOY_TOKEN DB_PASSWORD ONE_RUN SESSION; do test -n \"$(printenv \"$v\")\" || exit 1; done; echo bootstrap ok"
    environment = local.bootstrap_env
  }
}

output "bootstrap_env_names" {
  value = sort(keys(ephemeralasnull(local.bootstrap_env)))
}
```

`tofu apply`, after the plan has been shown (the ephemeral resources are opened and closed once for the plan too):

```text
ephemeral.local_command.vault_cli: Opening...
ephemeral.local_command.vault_cli: Open complete after 0s
module.token.ephemeral.random_password.session: Opening...
ephemeral.random_password.one_run: Opening...
random_password.stored: Creating...
module.token.ephemeral.random_password.session: Open complete after 0s
ephemeral.random_password.one_run: Open complete after 0s
terraform_data.bootstrap: Creating...
terraform_data.bootstrap: Provisioning with 'local-exec'...
terraform_data.bootstrap (local-exec): (output suppressed due to sensitive value in config)
random_password.stored: Creation complete after 0s [id=none]
terraform_data.bootstrap (local-exec): (output suppressed due to sensitive value in config)
terraform_data.bootstrap: Creation complete after 0s [id=75280f1e-2c5e-075b-1526-20d4e18ff75b]
module.token.ephemeral.random_password.session: Closing...
ephemeral.local_command.vault_cli: Closing...
ephemeral.random_password.one_run: Closing...
module.token.ephemeral.random_password.session: Close complete after 0s
ephemeral.random_password.one_run: Close complete after 0s
ephemeral.local_command.vault_cli: Close complete after 0s

Apply complete! Resources: 2 added, 0 changed, 0 destroyed.

Outputs:

bootstrap_env_names = tolist([
  "DB_PASSWORD",
  "DEPLOY_TOKEN",
  "ONE_RUN",
  "SESSION",
])
stored_password_length = 20
```

Then look at the state:

```text
$ tofu state pull | grep -c course-demo
0
$ tofu state pull | jq -c '[.resources[] | "\(.mode).\(.type).\(.name)"]'
["managed.random_password.stored","managed.terraform_data.bootstrap"]
$ tofu state pull | jq -r '.resources[] | select(.name=="stored") | .instances[0].attributes.result'
36TAysg9txdvYwPSHQie
```

None of the ephemeral values reached the state, and the ephemeral resources are not in it at all. The sensitive `random_password.stored` is there in plaintext.

### What the errors look like

OpenTofu checks these rules at `validate` time. Real messages from 1.13.12, after appending a few lines to the demo's `main.tf`:

An ephemeral value in a managed-resource argument:

```text
Error: Ephemeral value used in non-ephemeral context

  with terraform_data.leak,
  on main.tf line 75, in resource "terraform_data" "leak":
  75:   input = var.deploy_token

Attribute ".input" is referencing an ephemeral value but ephemeral values can
be referenced only by other ephemeral attributes or by write-only ones.
```

An ephemeral value in a root output, first without and then with `ephemeral = true`:

```text
Error: Output does not allow ephemeral value

  on main.tf line 75, in output "leak":
  75:   value = var.deploy_token

The value that was generated for the output is ephemeral, but it is not
configured to allow one.
```

```text
Error: Invalid output configuration

  on main.tf line 74:
  74: output "leak" {

Root modules are not allowed to have outputs defined as ephemeral
```

A child-module output that carries an ephemeral value but lacks `ephemeral = true` gives the same "Output does not allow ephemeral value" error.

### Ephemeral variables and saved plans

A saved plan never contains ephemeral values, so a root ephemeral variable must be given **again** when the plan is applied. OpenTofu 1.11 allows `-var` with `tofu apply <planfile>` for this. Non-ephemeral variables must keep the values they had at plan time. With `default` removed from `deploy_token`:

```text
$ tofu plan -out=p -var deploy_token=course-demo-token-A
$ tofu apply p

Error: No value for required variable

  on main.tf line 12:
  12: variable "deploy_token" {

Variable "deploy_token" is configured as ephemeral. This type of variables
need to be given a value during `tofu plan` and also during `tofu apply`.

$ tofu apply -var deploy_token=course-demo-token-A p
...
Apply complete! Resources: 2 added, 0 changed, 0 destroyed.
```

If the variable has a `default`, the apply uses the default instead, so give secret variables no default and let a missing value fail loudly.

### Write-only attributes with real providers

A write-only attribute (by convention `<name>_wo`) accepts a value, usually an ephemeral one, and passes it to the provider. OpenTofu then stores `null` for it in state. Because the stored value can't be compared with the new one, the provider pairs it with a `<name>_wo_version` argument. Bump the version to send a new value. Syntax only, because these need cloud accounts:

```hcl
ephemeral "random_password" "db" {
  length = 32
}

resource "aws_db_instance" "main" {
  # ...
  username            = "app"
  password_wo         = ephemeral.random_password.db.result
  password_wo_version = 1 # change to 2 to rotate
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id                = aws_secretsmanager_secret.db.id
  secret_string_wo         = ephemeral.random_password.db.result
  secret_string_wo_version = 1
}
```

Which attributes are write-only depends on the provider version. Check the provider docs, or run `tofu providers schema -json | jq` and look for `"write_only": true`. The `local` and `random` providers have none, which is why the runnable write-only example in Module 12 uses the `tls` provider.

[↑ Back to TOC](#table-of-contents)

---

## Sensitive vs Ephemeral vs Encryption

The three features solve different problems, and a secure project usually uses all three.

| | `sensitive = true` | `ephemeral` / write-only | State and plan encryption |
|---|---|---|---|
| Since | (inherited) | 1.11 | 1.7 |
| Hides the value in CLI output | Yes | Yes (ephemeral values are also sensitive) | No |
| Keeps it out of the state file | **No** | **Yes** | No: stored, but encrypted |
| Keeps it out of saved plans | **No** | **Yes** | No: stored, but encrypted |
| Protects against people with backend access | No | Yes (nothing to read) | Yes (without the key) |
| Protects against people with the key / `state pull` | No | Yes | **No** |
| Works with any provider | Yes | Only with providers that offer ephemeral resources / `*_wo` attributes | Yes |
| Cost | None | Values must be re-supplied every run; no drift detection on `*_wo` | Key management; lose the key, lose the state |

Related tools:

- `-show-sensitive` (1.9+) on `plan`, `apply`, `show` and `output` prints sensitive values in clear (`tofu console` still prints `(sensitive value)`). It is meant for debugging on your own machine; never put it in a CI job whose logs others can read.
- `issensitive(value)` (1.7+) returns `true` if the value is marked sensitive. In the demo, `tofu console` prints `true` for `issensitive(random_password.stored.result)`.
- `nonsensitive(value)` removes the mark, for values that are not secret even though they come from one. For example, the examples output `nonsensitive(length(random_password.db.result))`. On a value that is not sensitive it simply returns the value (`nonsensitive("plain")` gives `"plain"`).
- `sensitive(value)` adds the mark.

[↑ Back to TOC](#table-of-contents)

---

## Policy as Code

Code review catches some mistakes, but a reviewer reading a plan with 300 changes misses things. Policy as code turns your rules ("no world-writable files", "every module gets owner labels", "no deletes in production") into tests that run on every plan.

### Why test the plan, not the code

Static scanners read `.tf` files. That misses values that come from variables, modules, `for_each` expansion and defaults. The **plan** is what will actually happen. Every resource instance has its final arguments, and every action (create, update, delete, replace) is explicit. OpenTofu exports it as JSON:

```bash
tofu plan -out=tfplan
tofu show -json tfplan > plan.json
```

### The plan JSON in one minute

The parts that policies use most:

| Path | Content |
|---|---|
| `.resource_changes[]` | One entry per resource instance: `address`, `type`, `name`, `module_address`, `change.actions` (`["create"]`, `["update"]`, `["delete"]`, `["no-op"]`, `["delete","create"]` or `["create","delete"]` for replacements), `change.before`, `change.after`, `change.after_unknown`, `change.after_sensitive` |
| `.planned_values.root_module` | The resulting resource tree (with `child_modules`) |
| `.variables.<name>.value` | Root variable values |
| `.configuration.root_module` | The configuration: `resources`, `module_calls.<name>.expressions`, provider configs, with references instead of values |
| `.prior_state` | The state before the change |

`change.after` contains **values**. Sensitive values are written in clear and only listed in `after_sensitive`, so the JSON is as secret as the state.

### Writing Rego policies

[Conftest](https://www.conftest.dev/) runs [OPA](https://www.openpolicyagent.org/) Rego policies against structured files. By default it evaluates `deny`, `violation` and `warn` rules in `package main`, and every message a `deny` rule produces is a failure. [`examples/policy/`](examples/policy/) has three policies, written in Rego v1 syntax (the default since OPA 1.0):

[`file_permissions.rego`](examples/policy/file_permissions.rego): no world-writable files. A missing `file_permission` falls back to the provider default, `0777`:

```rego
package main

file_types := {"local_file", "local_sensitive_file"}

# Octal digit for "others" includes the write bit (2): 2, 3, 6 or 7.
world_writable(mode) if {
	other := substring(mode, count(mode) - 1, 1)
	other in {"2", "3", "6", "7"}
}

deny contains msg if {
	rc := input.resource_changes[_]
	rc.type in file_types
	some action in rc.change.actions
	action in {"create", "update"}
	perm := object.get(rc.change.after, "file_permission", "0777")
	world_writable(perm)
	msg := sprintf("%s: file_permission %q is world-writable; use 0644 or stricter", [rc.address, perm])
}
```

[`labels.rego`](examples/policy/labels.rego): every module call must pass `labels`, and the root `labels` variable must carry `owner` and `env`. The first rule reads the **configuration** part of the JSON, because module inputs are not resources:

```rego
package main

required_labels := {"owner", "env"}

deny contains msg if {
	some name, call in input.configuration.root_module.module_calls
	not call.expressions.labels
	msg := sprintf("module.%s: no labels argument; pass labels = var.labels", [name])
}

deny contains msg if {
	labels := input.variables.labels.value
	missing := required_labels - {k | labels[k]}
	count(missing) > 0
	msg := sprintf("var.labels is missing required keys: %v", [sort(missing)])
}

deny contains msg if {
	not input.variables.labels
	msg := "the root module has no labels variable"
}
```

[`deletions.rego`](examples/policy/deletions.rego): no destroys or replacements of protected types. A replacement contains `"delete"` too, so this catches both:

```rego
package main

protected_types := {"local_file", "local_sensitive_file", "terraform_data"}

deny contains msg if {
	rc := input.resource_changes[_]
	rc.type in protected_types
	"delete" in rc.change.actions
	kind := action_kind(rc.change.actions)
	msg := sprintf("%s: plan would %s it; deletions need an approved exception", [rc.address, kind])
}

action_kind(actions) := "destroy" if actions == ["delete"]

action_kind(actions) := "replace" if count(actions) == 2
```

### Unit-testing policies with `conftest verify`

Policies are code, so they get unit tests. Test files end in `_test.rego`, and rules named `test_*` feed hand-written inputs to the policy with `with input as …`. Because all three policies share `package main`, each test file filters `deny` down to its own messages, so a label rule doesn't break a permissions test. From [`file_permissions_test.rego`](examples/policy/file_permissions_test.rego):

```rego
package main

plan_with(perm) := {"resource_changes": [{
	"address": "local_file.config",
	"type": "local_file",
	"change": {"actions": ["create"], "after": {"file_permission": perm}},
}]}

# Only this file's rule: other rules (labels, deletions) see the same input.
perm_denials := {m | some m in deny; contains(m, "world-writable")}

test_0640_is_allowed if {
	count(perm_denials) == 0 with input as plan_with("0640")
}

test_0666_is_denied if {
	perm_denials == {"local_file.config: file_permission \"0666\" is world-writable; use 0644 or stricter"} with input as plan_with("0666")
}
```

```text
$ conftest verify -p examples/policy

14 tests, 14 passed, 0 warnings, 0 failures, 0 exceptions, 0 skipped
```

`conftest fmt policy/` formats Rego files (tabs, like `gofmt`). The course checker runs `conftest verify` on every `policy/` directory that has tests.

### Running the policies on a real plan

[`examples/run-policy.sh`](examples/run-policy.sh) runs the three CI steps (plan, show, conftest) against [`examples/guarded/`](examples/guarded/), a small configuration with a module call, a `labels` variable and two files. Arguments after `--` go to `tofu plan`. The plan JSON is written to a temporary directory and deleted on exit.

A compliant plan:

```text
$ ./run-policy.sh
==> tofu init
==> tofu plan -out (no extra arguments)
Plan: 3 to add, 0 to change, 0 to destroy.
==> tofu show -json
==> conftest test

5 tests, 5 passed, 0 warnings, 0 failures, 0 exceptions
```

A world-writable file, then a missing label (exit code 1 both times):

```text
$ ./run-policy.sh -- -var file_permission=0666
==> tofu init
==> tofu plan -out (-var file_permission=0666)
Plan: 3 to add, 0 to change, 0 to destroy.
==> tofu show -json
==> conftest test
FAIL - /tmp/tmp.MPChNp/plan.json - main - local_file.config: file_permission "0666" is world-writable; use 0644 or stricter

5 tests, 4 passed, 0 warnings, 1 failure, 0 exceptions

$ ./run-policy.sh -- -var 'labels={owner="me"}'
...
FAIL - /tmp/tmp.AEBpDF/plan.json - main - var.labels is missing required keys: ["env"]

5 tests, 4 passed, 0 warnings, 1 failure, 0 exceptions
```

A deletion. Apply first, then switch the report file off with `lifecycle { enabled = false }` (1.11):

```text
$ (cd guarded && tofu apply -auto-approve)
$ ./run-policy.sh -- -var enable_report=false
==> tofu init
==> tofu plan -out (-var enable_report=false)
Plan: 0 to add, 0 to change, 1 to destroy.
==> tofu show -json
==> conftest test
FAIL - /tmp/tmp.OLchIP/plan.json - main - local_file.report: plan would destroy it; deletions need an approved exception

5 tests, 4 passed, 0 warnings, 1 failure, 0 exceptions
```

The "5 tests" in `conftest test` output counts the rule checks Conftest ran on the input, not your unit tests.

### Other scanners

| Tool | What it checks | Input | Notes |
|---|---|---|---|
| [Conftest](https://www.conftest.dev/) / [OPA](https://www.openpolicyagent.org/) | Your own rules in Rego | Plan JSON (also YAML, Containerfiles, …) | Most flexible; you write and maintain the rules |
| [Checkov](https://www.checkov.io/) | Hundreds of built-in cloud security rules; custom rules in Python or YAML | `.tf` directory or plan JSON (`checkov -f plan.json`) | Good baseline for AWS/Azure/GCP |
| [Trivy](https://trivy.dev/) | Misconfiguration rules (the former tfsec engine) | `trivy config .` | tfsec is deprecated in favour of Trivy |
| [KICS](https://kics.io/) | Built-in queries (Rego) for many IaC formats | `.tf` directory | Single binary, many formats |
| [TFLint](https://github.com/terraform-linters/tflint) | Lint and provider-specific mistakes (invalid instance types, …) | `.tf` directory | Not a security tool on its own, but catches errors before plan |

HashiCorp **Sentinel** works only inside HCP Terraform and Terraform Enterprise. It is not available to OpenTofu pipelines, and OPA/Conftest is the usual replacement. Some OpenTofu-compatible platforms (Spacelift, env0, Scalr, Atlantis with Conftest) run OPA policies natively.

The scanners read the configuration as Terraform HCL. OpenTofu-only syntax (`.tofu` files, `language {}`, the `encryption` block, provider `for_each`) can confuse them. Run them on plan JSON where possible, and check how they handle `.tofu` files before you rely on them.

### Wiring policy into CI

Put the policy step in the plan job, between `tofu plan -out` and the upload of the plan artefact. Fail the job on `deny`, and post `warn` output next to the plan comment. Keep the policies in their own repository (or a versioned bundle fetched with `conftest pull`), so that a pull request can't weaken the rules it is checked against. The GitHub Actions and GitLab pipelines are in [Module 10](../10-cicd-integration/10-cicd-integration.md#policy-security-and-cost-checks). [Exercise 3](#exercise-3--hard-a-hardened-pipeline) builds the whole chain locally.

```yaml
# in the plan job, after "tofu plan -out=tfplan"
- name: Policy check
  run: |
    tofu show -json tfplan > "$RUNNER_TEMP/plan.json"
    conftest test --policy policy/ "$RUNNER_TEMP/plan.json"
    rm -f "$RUNNER_TEMP/plan.json"
```

[↑ Back to TOC](#table-of-contents)

---

## Supply-Chain Security

Every provider is a binary that runs on your CI runner with your cloud credentials. A tampered provider can do anything those credentials allow.

### Provider signatures and the registry

When `tofu init` downloads a provider from [registry.opentofu.org](https://search.opentofu.org/), it checks the package two ways:

1. The registry returns the package's `SHA256SUMS` file and a GPG signature over it. OpenTofu checks the signature against the publisher's public key, which the registry also lists, and checks the zip against the sums. The init output says `Package authenticated: signed`.
2. The package's hashes are recorded in `.terraform.lock.hcl`. From then on, every `init`, on every machine, must match those hashes, whatever the source.

The first check protects you on first download, and the second protects every install after that. The lock file only helps if you **commit it**.

### The lock file: `h1:` and `zh:` hashes

| Scheme | Hash of | Can be checked against |
|---|---|---|
| `zh:` | The `.zip` archive, as listed in the signed `SHA256SUMS` | The original zip (registry, network mirror, packed filesystem mirror) |
| `h1:` | The **unpacked** contents of the package (a hash over each file's name and hash) | Any form: zip, unpacked mirror directory, plugin cache |

Since **1.12**, `tofu init` writes checksums for **all platforms** the registry knows when it creates or updates the lock file. That makes `tofu providers lock` unnecessary for the common case (a team using Linux CI and macOS laptops). An older lock file is filled in too: on 1.13.12, a plain `tofu init` against the registry turned a lock entry with 2 `h1:` hashes into one with 15 `h1:` and 15 `zh:`. With the two providers of [`examples/supply-chain/`](examples/supply-chain/), a plain `tofu init` recorded 30 `h1:` and 30 `zh:` hashes (15 of each per provider). From the registry, `-platform` makes no difference: `tofu providers lock` with one platform or with three wrote the same 15 + 15 for `hashicorp/random`.

You still need `tofu providers lock -platform=…` when the lock file is built from a **mirror** (`-fs-mirror`, `-net-mirror`, `-oci-mirror`), because a mirror only knows the packages it holds. In the same test, `tofu init` through a filesystem mirror recorded a single `h1:` hash (the local platform) and no `zh:`, and `tofu providers lock -fs-mirror=… -platform=linux_amd64 -platform=linux_arm64` recorded two.

```bash
# lock file built from a mirror: name every platform your team runs on
tofu providers lock -fs-mirror=/srv/tofu/providers \
  -platform=linux_amd64 -platform=linux_arm64 -platform=darwin_arm64

# after a provider upgrade: review the lock file diff like code
tofu init -upgrade && git diff .terraform.lock.hcl
```

See [Lock Files Across Platforms](../02-installation/02-installation.md#lock-files-across-platforms) in Module 02 for the basics.

### Provider installation methods

The `provider_installation` block of the CLI configuration file (`~/.tofurc`, or the file named in `TF_CLI_CONFIG_FILE`) decides where providers may come from. See [Module 02](../02-installation/02-installation.md#cli-configuration-file) for the file itself.

```hcl
provider_installation {
  # A directory, in packed (zip) or unpacked layout.
  filesystem_mirror {
    path    = "/srv/tofu/providers"
    include = ["registry.opentofu.org/hashicorp/*"]
  }

  # An HTTPS server that implements the provider network mirror protocol.
  network_mirror {
    url     = "https://tofu-mirror.example.internal/providers/"
    include = ["registry.opentofu.org/*/*"]
  }

  # Everything else straight from the origin registry...
  direct {
    # ...except what must come from a mirror.
    exclude = ["registry.opentofu.org/*/*"]
  }
}
```

- OpenTofu checks each method in order and uses the first that matches. `exclude` beats `include`.
- **No `direct {}` block means no internet access** for providers: anything not in a mirror fails.
- `dev_overrides` replaces a provider with a local build and skips all verification. Use it for provider development only, never in CI.
- `TF_PLUGIN_CACHE_DIR` is a cache, not a source of trust: entries are still checked against the lock file.

### Walkthrough: an air-gapped install

[`examples/supply-chain/airgap-demo.sh`](examples/supply-chain/airgap-demo.sh) simulates a connected machine and an air-gapped machine in two scratch directories. The configuration pins `hashicorp/random` 3.9.1 and `hashicorp/local` 2.9.1. The offline CLI configuration is [`offline.tfrc.example`](examples/supply-chain/offline.tfrc.example), a `filesystem_mirror` with no `direct` block.

**1. Mirror the providers** on the connected side. `tofu providers mirror` downloads each provider for the requested platforms and checks its signature:

```text
- Mirroring hashicorp/local...
  - Selected v2.9.1 to meet constraints 2.9.1
  - Downloading package for linux_amd64...
  - Package authenticated: signed
  - Downloading package for linux_arm64...
  - Package authenticated: signed
- Mirroring hashicorp/random...
  - Selected v3.9.1 to meet constraints 3.9.1
  - Downloading package for linux_amd64...
  - Package authenticated: signed
  - Downloading package for linux_arm64...
  - Package authenticated: signed
--- mirror layout ---
./registry.opentofu.org/hashicorp/local/2.9.1.json
./registry.opentofu.org/hashicorp/local/index.json
./registry.opentofu.org/hashicorp/local/terraform-provider-local_2.9.1_linux_amd64.zip
./registry.opentofu.org/hashicorp/local/terraform-provider-local_2.9.1_linux_arm64.zip
./registry.opentofu.org/hashicorp/random/3.9.1.json
./registry.opentofu.org/hashicorp/random/index.json
./registry.opentofu.org/hashicorp/random/terraform-provider-random_3.9.1_linux_amd64.zip
./registry.opentofu.org/hashicorp/random/terraform-provider-random_3.9.1_linux_arm64.zip
```

The same directory also works as a **network mirror**: serve it over HTTPS and point `network_mirror.url` at it. The `index.json` and `<version>.json` files are the network mirror protocol.

**2. Lock**, still on the connected side, against the registry. The registry supplies the hashes of every platform it lists, so no `-platform` flags are needed (and they would not change the result). The lock file goes into Git:

```text
provider "registry.opentofu.org/hashicorp/random" {
  version     = "3.9.1"
  constraints = "3.9.1"
  hashes = [
    "h1:38E2VQmQDhws/3AL3D/EzBGuCseepyZRIswAOx8CqoQ=",
    "h1:7+qv9kpOpBC9EUPCubnPxh603tu3l9EIMMBkpbt1H1Y=",
    ...
random: 15 h1 hashes, 15 zh hashes
```

**3. Init on the air-gapped side** with `TF_CLI_CONFIG_FILE` pointing at the offline configuration:

```text
Initializing provider plugins...
- Reusing previous version of hashicorp/local from the dependency lock file
- Reusing previous version of hashicorp/random from the dependency lock file
- Installing hashicorp/random v3.9.1...
- Installing hashicorp/local v2.9.1...
- Installed hashicorp/random v3.9.1 (unauthenticated)
- Installed hashicorp/local v2.9.1 (unauthenticated)

Outputs:

server = "poetic-sponge"
```

`(unauthenticated)` means there is no GPG signature to check in a filesystem mirror. The package was still checked against the **lock file** hashes, and that is why the lock file is created on the connected side, where signatures were verified.

**4. A provider that is not in the mirror** cannot be pulled from the internet:

```text
Error: Failed to query available provider packages

Could not retrieve the list of available versions for provider hashicorp/tls:
provider registry.opentofu.org/hashicorp/tls was not found in any of the
search locations

  - /tmp/tmp.oFmOGP/mirror
```

**And a tampered package is refused.** In a separate run, an unpacked mirror (`registry.opentofu.org/hashicorp/random/3.9.1/linux_amd64/…`) had one extra file planted next to the provider binary. The `h1:` hash no longer matched the lock file:

```text
Error: Failed to install provider

Error while installing hashicorp/random v3.9.1: the local package for
registry.opentofu.org/hashicorp/random 3.9.1 doesn't match any of the
checksums previously recorded in the dependency lock file (this might be
because the available checksums are for packages targeting different
platforms); for more information:
https://opentofu.org/docs/language/files/dependency-lock/#checksum-verification
```

Appending bytes to a **zip** in a packed mirror, on the other hand, went unnoticed in the same test, because the `h1:` hash covers the unpacked files and the zip still unpacked to the same contents. The hashes protect what runs, not the archive.

### OCI registry mirrors

Since **1.10**, OpenTofu can install providers from an OCI registry (Harbor, Zot, GitLab, GHCR, Artifactory, …), so you can reuse the registry that already holds your container images, with its access control and replication. In the CLI configuration, an `oci_mirror` block maps provider addresses to OCI repositories with a `repository_template`, and takes the usual `include`/`exclude`. Since **1.13**, `tofu providers lock -oci-mirror=…` can build the lock file from such a mirror. Modules can come from OCI too (`source = "oci://…"`, 1.10). The exact template syntax and the publishing steps are in the [OCI registries documentation](https://opentofu.org/docs/cli/oci_registries/).

### Pinning and update bots

- **Providers:** use a pessimistic constraint (`~> 5.70`) in reusable modules and let the **lock file** pin the exact version in root modules. Upgrade on purpose with `tofu init -upgrade`, in a pull request.
- **Modules:** the lock file does **not** cover modules. Pin registry modules to an exact `version`, and Git sources to a tag or, better, a commit (`?ref=<sha>`). See [Module 06](../06-modules/06-modules.md).
- **OpenTofu itself:** pin the version in CI (container image tag or `setup-opentofu` version) and declare it in `language { compatible_with { opentofu = ">= 1.13.0" } }`. Since 1.12, `required_version` in a `.tf` file is not enforced. See [Declaring the OpenTofu Version](../02-installation/02-installation.md#declaring-the-opentofu-version).
- **Update bots:** [Renovate](https://docs.renovatebot.com/modules/manager/terraform/) understands `required_providers`, module versions and `.terraform.lock.hcl` (it updates the hashes too). GitHub Dependabot's `terraform` ecosystem updates providers and modules. Either way the update arrives as a pull request that goes through the same plan and policy gates.

[↑ Back to TOC](#table-of-contents)

---

## Hardening CI

[Module 10](../10-cicd-integration/10-cicd-integration.md) built the pipelines. This checklist covers what makes them safe:

| Control | Why | How |
|---|---|---|
| **OIDC, not static keys** | A leaked long-lived key works until someone notices. An OIDC token lives for minutes and is bound to the repo/branch/environment | GitHub `id-token: write` + cloud trust policy on `sub` (repo, environment); see [Module 10](../10-cicd-integration/10-cicd-integration.md#credentials-and-oidc) |
| **Separate plan and apply identities** | A pull request plan must not be able to change infrastructure | Plan role: read-only plus state read. Apply role: write, only on the protected branch/environment |
| **Least privilege** | The provider can do whatever the role can | One role per stack/environment; deny `iam:*`-style escalation; separate state bucket access |
| **Protected environments** | A human approves production applies | GitHub environments with required reviewers, GitLab protected environments, `when: manual` |
| **No secrets in Git** | History is forever | No secret `*.tfvars` in Git (use `TF_VAR_*` from the CI secret store, or ephemeral values), secret scanning (gitleaks, GitHub push protection) |
| **Encrypt saved plans** | The plan artefact holds prior state and planned values | `plan { method = …; enforced = true }`; short artefact retention (1 day), not public |
| **Never upload plan JSON** | It is plaintext, sensitive values included | Generate it in the job, run policies, delete it |
| **Don't echo secrets** | Logs live longer than secrets | Never `-show-sensitive` in CI; mask variables; `TF_LOG=trace` logs can contain request bodies |
| **Pin actions and images** | A moving tag is a supply-chain input too | Pin third-party actions to a commit SHA, container images to a digest |
| **Trusted policy source** | A pull request must not weaken its own checks | Policies from a separate repo or a pinned bundle |
| **Fork pull requests** | Untrusted code + secrets = exfiltration | Never run `plan` with credentials on `pull_request_target` from forks. Provider code and `external` data sources execute during plan |

The last row is easy to miss: **`tofu plan` runs code.** Providers, `external` data sources, the `external` key provider and `local_command` ephemeral resources all execute programs during plan. A plan of an untrusted pull request with production credentials is remote code execution with those credentials.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/) (see [`solutions/README.md`](solutions/README.md)).

### Exercise 1 — Easy: Encrypt an existing state with `TF_ENCRYPTION`

Start from a configuration with a `random_password` and a `terraform_data` and **no encryption block**.

1. Apply it and show that the password is readable in `terraform.tfstate`.
2. Write a `TF_ENCRYPTION` value with a `pbkdf2` key provider, an `aes_gcm` method, an `unencrypted` fallback, and apply again. Show that the state now has `encrypted_data` and no `resources`.
3. Change `TF_ENCRYPTION` to the steady state (no fallback, `enforced = true` for `state` and `plan`) and show that `tofu plan` reports no changes.
4. Prove that the password no longer appears in the state file, and that `tofu plan` fails without `TF_ENCRYPTION`.

Do not put the passphrase in any file in Git.

### Exercise 2 — Medium: Your own policies, with tests

Write Conftest policies and unit tests for these rules:

1. **deny** a `random_password` that is created with `length < 16`
2. **deny** a `local_file` (not `local_sensitive_file`) whose filename ends in `.pem`, `.key` or `.p12`, because it holds key material
3. **warn** (don't fail) on every replacement

Write at least two tests per rule, one passing and one failing, and get `conftest verify` green. Then build a small configuration with variables that can trigger each rule, and run it through [`examples/run-policy.sh`](examples/run-policy.sh) with `-C` and `-p`.

### Exercise 3 — Hard: A hardened pipeline

Write a script that models a hardened CI run against [`examples/guarded/`](examples/guarded/):

1. Mirror the providers into a directory and create the lock file on the connected side (from the registry, so it holds every platform's checksums).
2. `tofu init` **offline**, with a CLI config that allows only the mirror.
3. `tofu plan -out` with plan **and** state encryption configured only through `TF_ENCRYPTION`, using a passphrase from an environment variable (refuse to run if it is shorter than 16 characters). Prove that the saved plan is encrypted.
4. Run the policies from [`examples/policy/`](examples/policy/) on the plan JSON. On a violation, exit with code 3 and apply nothing.
5. Apply exactly the saved plan.
6. Prove that neither the state, its backup nor the saved plan contains state content in plaintext, and that the plan JSON was deleted.

Work on a scratch copy so the example directory stays clean. Make it pass `shellcheck`.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. A colleague says "the database password is marked `sensitive`, so it's safe in our S3 state bucket". What is wrong with that?
   <details><summary>Answer</summary><code>sensitive</code> only hides the value in CLI output. The state (and any saved plan) stores it in plaintext, so anyone who can read the bucket can read the password. Encrypt the state, or better, keep the password out of state entirely with an ephemeral resource and a write-only attribute.</details>

2. What does `enforced = true` in a `state` block prevent, and what does it not prevent?
   <details><summary>Answer</summary>It prevents OpenTofu from <strong>writing</strong> unencrypted state. A configuration whose primary method is <code>unencrypted</code> fails with "Unencrypted method is forbidden". It does not control reading, which is decided by <code>method</code> and <code>fallback</code>, and it does not stop people who have the key from running <code>tofu state pull</code>.</details>

3. Why must you never just rename a `key_provider` block in a project whose state is already encrypted, and what are the two safe ways to change it?
   <details><summary>Answer</summary>The key metadata in the state is stored under the provider's name (<code>key_provider.pbkdf2.v1</code>). After a rename OpenTofu can't find it and can't decrypt. Either add the new provider and method next to the old ones, with the old method as <code>fallback</code> for one apply, or set <code>encrypted_metadata_alias</code> so that the metadata name no longer depends on the block name.</details>

4. Your CI uploads `tfplan` and `plan.json` as artefacts for the apply job. Which of them can plan encryption protect?
   <details><summary>Answer</summary>Only <code>tfplan</code>. <code>plan.json</code> comes from <code>tofu show -json</code>, which decrypts and prints every value, sensitive ones included. It must not be uploaded. Generate it in the job that runs the policies and delete it there.</details>

5. Can you use an ephemeral variable in `terraform_data.input`? In a provisioner's `environment`? In a root-module output with `ephemeral = true`?
   <details><summary>Answer</summary>No ("Ephemeral value used in non-ephemeral context"). Yes: provisioners, <code>connection</code> and <code>provider</code> blocks may use ephemeral values. No: root modules may not have ephemeral outputs ("Root modules are not allowed to have outputs defined as ephemeral"). Use <code>ephemeralasnull()</code> to output the non-secret parts.</details>

6. A write-only attribute stores `null` in state. How does the provider know when to send a new value?
   <details><summary>Answer</summary>Through the companion <code>*_wo_version</code> argument, which is stored normally. When you change it (for example from 1 to 2), the plan shows an update and the provider sends the current write-only value.</details>

7. During an air-gapped `tofu init` the output says `Installed hashicorp/random v3.9.1 (unauthenticated)`. Is the package unverified?
   <details><summary>Answer</summary>No. A filesystem mirror has no GPG signature to check, hence "unauthenticated", but OpenTofu still checks the package against the hashes in the committed <code>.terraform.lock.hcl</code>. A changed package fails with "doesn't match any of the checksums previously recorded in the dependency lock file". The trust comes from creating the lock file on a machine that verified the signatures.</details>

8. Why should Conftest policies usually run on plan JSON rather than on `.tf` files, and why can't you use Sentinel with OpenTofu?
   <details><summary>Answer</summary>The plan has the final values after variables, defaults, modules and <code>for_each</code> are resolved, plus the explicit actions (create, update, delete, replace), so rules such as "no deletions" are only possible there. Sentinel is part of HCP Terraform and Terraform Enterprise and doesn't run outside them. OPA/Conftest, Checkov, Trivy and KICS work with any pipeline.</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu — State and plan encryption](https://opentofu.org/docs/language/state/encryption/): every key provider and method, with the external protocols
- [OpenTofu — Ephemerality](https://opentofu.org/docs/language/ephemerality/): ephemeral resources, variables, outputs and write-only attributes
- [OpenTofu — Dependency lock file](https://opentofu.org/docs/language/files/dependency-lock/): `h1:`/`zh:` hashes and checksum verification
- [OpenTofu — CLI configuration file](https://opentofu.org/docs/cli/config/config-file/): `provider_installation`, mirrors, credentials
- [OpenTofu — `tofu providers mirror`](https://opentofu.org/docs/cli/commands/providers/mirror/) and [`tofu providers lock`](https://opentofu.org/docs/cli/commands/providers/lock/)
- [OpenTofu — OCI registries](https://opentofu.org/docs/cli/oci_registries/)
- [OpenTofu — JSON output format](https://opentofu.org/docs/internals/json-format/): the plan JSON schema
- [Conftest documentation](https://www.conftest.dev/) and [OPA policy language (Rego)](https://www.openpolicyagent.org/docs/policy-language)
- [Checkov](https://www.checkov.io/), [Trivy misconfiguration scanning](https://trivy.dev/), [KICS](https://kics.io/)
- [GitHub — Security hardening for GitHub Actions](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions)

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| Threat model | State, saved plans, plan JSON, logs and CI credentials all leak secrets; `.tf` review alone is not enough |
| `sensitive` | Hides output only; values stay in plaintext in state and plans |
| State/plan encryption (1.7) | Client-side AES-GCM; key providers `pbkdf2`, `aws_kms`, `gcp_kms`, `openbao`, `azure_vault` (1.11), `external` (1.10) |
| `enforced` | Blocks unencrypted **writes**; `fallback` is for **reads** during migrations |
| Migrate / rotate | New names + old method as `fallback` for one apply; never rename in place; `encrypted_metadata_alias` (1.9) |
| `TF_ENCRYPTION` | Same blocks as the code, merged, environment wins; keeps keys out of Git |
| Lost key | Lost state. No recovery. |
| Ephemeral (1.11) | Never stored; allowed in providers, provisioners, `connection`, write-only attributes, ephemeral outputs of child modules |
| Write-only (`*_wo`) | `null` in state; bump `*_wo_version` to resend |
| Policy as code | Rego on `tofu show -json`; unit tests with `conftest verify`; fail the plan job on `deny` |
| Supply chain | Signed packages, committed lock file (all-platform hashes at init since 1.12), mirrors without `direct {}` for air-gapped networks, OCI mirrors (1.10) |
| CI hardening | OIDC, split plan/apply roles, protected environments, encrypted short-lived plan artefacts, no plan JSON uploads, no credentials for fork PRs |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 16 — Migrating from Terraform](../16-migrating-from-terraform/16-migrating-from-terraform.md)**

Move an existing Terraform project to OpenTofu safely: state compatibility, the registry and lock file, Terraform-only features, and how to roll back.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
