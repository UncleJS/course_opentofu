<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 16 — Migrating from Terraform

[![Module](https://img.shields.io/badge/module-16%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Intermediate%2FAdvanced-orange?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-120%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
- [Why Migrate (and When Not To)](#why-migrate-and-when-not-to)
  - [Licensing Context](#licensing-context)
  - [Reasons to Move, Reasons to Wait](#reasons-to-move-reasons-to-wait)
- [Compatibility Matrix](#compatibility-matrix)
  - [Supported Migration Paths](#supported-migration-paths)
  - [State Files](#state-files)
  - [Providers and the Registry Remap](#providers-and-the-registry-remap)
  - [The Dependency Lock File](#the-dependency-lock-file)
  - [Version Constraints and `.tofu` Files](#version-constraints-and-tofu-files)
  - [Environment Variables and CLI Configuration](#environment-variables-and-cli-configuration)
- [Features That Differ](#features-that-differ)
  - [OpenTofu-Only Features](#opentofu-only-features)
  - [Terraform-Only and Diverged Features](#terraform-only-and-diverged-features)
- [The Migration Runbook](#the-migration-runbook)
  - [Pre-flight](#pre-flight)
  - [Cutover](#cutover)
  - [CI Switch and Team Rollout](#ci-switch-and-team-rollout)
  - [Leaving HCP Terraform or the `remote` Backend](#leaving-hcp-terraform-or-the-remote-backend)
  - [Rollback Plan](#rollback-plan)
- [Hands-On Migration Lab](#hands-on-migration-lab)
- [Mixed Estates and Coexistence](#mixed-estates-and-coexistence)
  - [One Repository, Two Tools](#one-repository-two-tools)
  - [Lock File Ping-Pong](#lock-file-ping-pong)
  - [Running Both Tools in CI](#running-both-tools-in-ci)
  - [Interdependent Configurations](#interdependent-configurations)
- [Common Migration Errors](#common-migration-errors)
  - [Provider Not in the OpenTofu Registry](#provider-not-in-the-opentofu-registry)
  - [Hostname Is Required for the Cloud Backend](#hostname-is-required-for-the-cloud-backend)
  - [Terraform Cannot Load OpenTofu Provider Addresses](#terraform-cannot-load-opentofu-provider-addresses)
  - [Resource Type Mismatch on Rollback](#resource-type-mismatch-on-rollback)
  - [Unsupported Block Type](#unsupported-block-type)
  - [Encrypted State Read by the Wrong Tool](#encrypted-state-read-by-the-wrong-tool)
  - [A Version Constraint That Does Nothing](#a-version-constraint-that-does-nothing)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Dry-Run Migration and Rollback Rehearsal](#exercise-1--easy-dry-run-migration-and-rollback-rehearsal)
  - [Exercise 2 — Medium: Retire `null_resource` with `moved`](#exercise-2--medium-retire-null_resource-with-moved)
  - [Exercise 3 — Hard: The Point of No Return](#exercise-3--hard-the-point-of-no-return)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Most OpenTofu users did not start with OpenTofu. They have Terraform configurations, Terraform state, Terraform lock files and CI pipelines that call `terraform`. This module is about moving that estate to OpenTofu safely: what is compatible, what is not, the order of operations, and how to get back if something goes wrong.

The short version: for a configuration that uses only features both tools share, migration is `tofu init`, `tofu plan` (no changes), `tofu apply` (no-op). The work is in everything around that: backups, lock files, CI, remote backends, OpenTofu-only features that close the door behind you, and the Terraform-only features that block the move.

**Learning objectives.** By the end of this module you will be able to:

- Explain the licensing background of the fork in neutral, factual terms
- Pick the right migration path for a given Terraform version and predict what changes in state and lock file
- Use `.tofu` files and the `language` block so one repository works with both tools
- Name the OpenTofu-only features that break rollback, and the Terraform-only features that block migration
- Run a migration with a written runbook, including the HCP Terraform / `remote` backend case
- Roll back to Terraform, and know when rollback stops being possible
- Diagnose the common migration errors from their real output

**Prerequisites:**

- Modules [05 (state)](../05-state-management/05-state-management.md), [09 (backends and encryption)](../09-backends-and-remote-state/09-backends-and-remote-state.md) and [10 (CI/CD)](../10-cicd-integration/10-cicd-integration.md)
- OpenTofu 1.13 installed (`tofu version`)
- Optional: rootless Podman, to run Terraform in a throwaway container for the rollback steps

The lab is in [`examples/`](examples/) (see [`examples/README.md`](examples/README.md)). Every output in this module is real. OpenTofu output comes from OpenTofu 1.13.12, `hashicorp/random` 3.9.1 and `hashicorp/null` 3.3.2. Terraform output comes from Terraform 1.5.7 and 1.17.3, run from the official `docker.io/hashicorp/terraform` images under rootless Podman.

[↑ Back to TOC](#table-of-contents)

---

## Why Migrate (and When Not To)

### Licensing Context

| Date | Event |
|---|---|
| 2023-08-10 | HashiCorp announces that its products, Terraform included, move from the Mozilla Public License 2.0 (MPL-2.0) to the Business Source License 1.1 (BUSL). Terraform 1.5.x is the last MPL-2.0 release line; Terraform 1.6.0 and later are BUSL. |
| 2023-08-15 | The OpenTF manifesto asks for Terraform to return to an open-source license. |
| 2023-09-20 | The Linux Foundation announces the fork, now named OpenTofu. |
| 2024-01-10 | OpenTofu 1.6.0, the first stable release. |
| 2025 | OpenTofu is accepted into the CNCF as a Sandbox project. |

OpenTofu is licensed under MPL-2.0 (the license of the `opentofu/opentofu` repository). The BUSL allows most use, but restricts offering the software in products that compete with HashiCorp; whether that matters to you is a question for your own legal review, not for this course. Technically, the consequences are:

- OpenTofu forked from the last MPL-2.0 Terraform code. Both projects have added features independently since then, so "compatible" means "compatible for the shared feature set", not "identical".
- OpenTofu runs its own provider and module registry, `registry.opentofu.org`. The providers themselves are the same open-source plugins (most providers are MPL-2.0), rebuilt and republished.
- OpenTofu cannot ship Terraform's newer source code, so a feature Terraform added after the fork exists in OpenTofu only if OpenTofu implemented it separately.

### Reasons to Move, Reasons to Wait

Typical reasons to move:

- Licensing or governance policy (open-source license, foundation-governed project)
- OpenTofu-only features you want: state and plan encryption, early evaluation, provider `for_each`, `-exclude`, the `enabled` meta-argument, `.tofu` files (see [OpenTofu-Only Features](#opentofu-only-features))
- Consolidating on one tool across teams that already use OpenTofu

Reasons to wait, or to migrate only part of an estate:

- The configuration depends on HCP Terraform or Terraform Enterprise features beyond state storage: remote runs, Sentinel policies, run tasks, Stacks, no-code modules
- It uses Terraform-only language features, such as `action` blocks or `terraform query` (Terraform 1.14+)
- It uses a provider or module that is not published on the OpenTofu registry, and you can't mirror it
- Nobody owns the rollback plan. A migration without a tested way back is a bet, not a change.

[↑ Back to TOC](#table-of-contents)

---

## Compatibility Matrix

### Supported Migration Paths

Up to OpenTofu 1.9, the documentation had one guide per Terraform minor version. Each one asked you to upgrade Terraform to a specific patch release, migrate to a specific OpenTofu release, and then upgrade OpenTofu normally:

| Migrating from | Upgrade Terraform to | Migrate first to | Code changes the guide asked for |
|---|---|---|---|
| Terraform 1.5.x or older | 1.5.7 | OpenTofu 1.6.2 | None |
| Terraform 1.6.x | 1.6.6 | OpenTofu 1.6.2 | S3 backend: drop `skip_s3_checksum`; drop `endpoints.sso` / `AWS_ENDPOINT_URL` and verify |
| Terraform 1.7.x | 1.7.5 | OpenTofu 1.7.1 | As 1.6, plus `removed` blocks: drop `lifecycle` (and drop the whole block if it had `destroy = true`); restructure tests with `override_*` inside `mock_provider` |
| Terraform 1.8.x | 1.8.2 | OpenTofu 1.8.2 | As 1.7, plus refactor `provider::terraform::encode_tfvars` / `decode_tfvars` / `encode_expr` |
| Terraform 1.9.x | 1.9.8 | OpenTofu 1.9.0 | As 1.8, plus restructure input validations that refer to other variables |

Since OpenTofu 1.10 the documentation has a single [Migration Guide](https://opentofu.org/docs/intro/migration/migration-guide/) for all Terraform 1.x versions: back up, install, `tofu init`, `tofu plan`, `tofu apply`, test a small change. Several "code changes" in the old table are no longer needed, because OpenTofu has since implemented the feature itself:

| Old incompatibility | Supported in OpenTofu since |
|---|---|
| `override_resource` / `override_data` inside `mock_provider` | 1.9 |
| Input validation that refers to other variables | 1.9 |
| `removed` blocks with `lifecycle` (and provisioners) | 1.10 |
| `provider::terraform::encode_tfvars` / `decode_tfvars` / `encode_expr` | 1.10 |
| Cross-type `moved` (for example `null_resource` → `terraform_data`) | 1.10 |
| Ephemeral resources, ephemeral variables/outputs, write-only attributes | 1.11 |
| `import` with `identity` | 1.12 |

So the practical rule for 2026: **upgrade Terraform to the latest patch of your minor version, get a clean plan, and migrate straight to the current OpenTofu (1.13.x).** Then check the configuration against [Terraform-Only and Diverged Features](#terraform-only-and-diverged-features). Both ends were tested for this module: a state written by Terraform 1.5.7 and one written by Terraform 1.17.3 both gave `No changes.` under OpenTofu 1.13.12. That shows the state format is compatible; it is not a promise about every feature of every configuration.

### State Files

Both tools use state format version 4. OpenTofu reads Terraform 1.x state without conversion. The first OpenTofu write changes three things and nothing else (real diff from the lab, `serial` ignored):

```
<       "provider": "provider[\"registry.terraform.io/hashicorp/null\"]",
---
>       "provider": "provider[\"registry.opentofu.org/hashicorp/null\"]",
...
<   "terraform_version": "1.5.7",
---
>   "terraform_version": "1.13.12",
```

- `terraform_version` records the OpenTofu version that wrote the state. The field keeps its name.
- Provider addresses on `registry.terraform.io` are read as `registry.opentofu.org` and written back that way. OpenTofu does this unless the configuration spells out the full `registry.terraform.io/...` address, or `OPENTOFU_STATEFILE_PROVIDER_ADDRESS_TRANSLATION=0` is set.
- `serial` goes up and `lineage` stays the same, so it is the same state.

The provider address change is what makes "just run Terraform again" fail after an OpenTofu apply (see [Terraform Cannot Load OpenTofu Provider Addresses](#terraform-cannot-load-opentofu-provider-addresses)). The data inside the resources is untouched.

### Providers and the Registry Remap

Providers are separate plugin binaries that talk to the core over the same gRPC plugin protocol (versions 5 and 6), so any provider that works with Terraform works with OpenTofu. What changes is **where it comes from**:

| Source in `required_providers` | Terraform installs from | OpenTofu installs from |
|---|---|---|
| `hashicorp/random` (short form) | `registry.terraform.io` | `registry.opentofu.org` |
| `registry.terraform.io/hashicorp/random` (full form) | `registry.terraform.io` | `registry.terraform.io`, exactly as written |
| `examplecorp/widget` | `registry.terraform.io` | `registry.opentofu.org`. If it isn't published there, `tofu init` fails |

The short form is the portable one. With the full `registry.terraform.io/...` form, OpenTofu downloads from HashiCorp's registry (real output: `Installed registry.terraform.io/hashicorp/random v3.9.1 (signed, key ID 34365D9472D7468F)`), and the state and lock file keep that address. Before migrating, search the configuration and all modules for `registry.terraform.io` and decide on purpose.

For providers missing from the OpenTofu registry: ask the author to publish them, [open a registry issue](https://github.com/opentofu/registry/issues/new/choose), or serve them yourself with a `provider_installation` mirror in the CLI configuration (module 02).

### The Dependency Lock File

`.terraform.lock.hcl` keeps its name. Since 1.10, `tofu init` rewrites Terraform's entries for the providers the OpenTofu project republishes (real output from the lab):

```
Warning: Dependency lock file entries automatically updated

OpenTofu automatically rewrote some entries in your dependency lock file:
  - registry.terraform.io/hashicorp/null => registry.opentofu.org/hashicorp/null
  - registry.terraform.io/hashicorp/random => registry.opentofu.org/hashicorp/random

The version selections were preserved, but the hashes were not because the
OpenTofu project's provider releases are not byte-for-byte identical.
```

- **Versions are kept.** You migrate on exactly the provider versions Terraform used, which keeps the plan clean. Change provider versions in a separate change, not during the migration.
- **Hashes are replaced.** Since 1.12, `tofu init` records `h1:` and `zh:` hashes for every platform the registry lists, and fills them into an existing lock file too, so `tofu providers lock -platform=...` is only needed when providers come from a mirror.
- **Third-party namespaces are not remapped,** because OpenTofu can't assume they are equivalent. For those, `tofu init -upgrade` selects new versions within the constraints, or you delete the entry and run `tofu init`. Both mean a provider version change, so plan carefully.
- On OpenTofu older than 1.10 there is no remap. Delete the lock file, run `tofu init`, and check that the same versions were selected.

Commit the rewritten lock file in the same change that switches CI to `tofu`.

### Version Constraints and `.tofu` Files

This is the biggest trap for dual-tool repositories:

| File | Block | OpenTofu 1.8–1.11 | OpenTofu 1.12+ | Terraform |
|---|---|---|---|---|
| `versions.tf` | `terraform { required_version }` | Enforced | **Ignored** (taken to be Terraform's constraint) | Enforced |
| `versions.tofu` | `terraform { required_version }` | Enforced | Enforced | File never read |
| any `.tofu` / `.tf` | `language { compatible_with { opentofu = "..." } }` | Error (unknown block) | Enforced | Error in a `.tf` file (`Unsupported block type`) |

And the file rule, from OpenTofu 1.8: **when `foo.tofu` and `foo.tf` both exist, OpenTofu loads only `foo.tofu`.** Terraform does not read `.tofu` files at all. So a `versions.tofu` replaces `versions.tf` for OpenTofu, and must repeat everything in it, `required_providers` included.

The legacy lab project keeps its Terraform constraint `required_version = ">= 1.5.0"` in `versions.tf`. Terraform enforces it, and OpenTofu 1.13 ignores it. A constraint that OpenTofu ignores is easy to miss, so verify it:

```
$ cat versions.tf
terraform {
  required_version = ">= 99.0.0"
}
$ tofu init -backend=false
Initializing provider plugins...
- terraform.io/builtin/terraform is built in to OpenTofu
...
```

Add a `versions.tofu` with `required_version = ">= 1.14.0"`, and the same OpenTofu 1.13.12 refuses:

```
Error: Incompatible module

  on versions.tofu line 2, in terraform:
   2:   required_version = ">= 1.14.0"

This module is not compatible with OpenTofu v1.13.12.
```

[One Repository, Two Tools](#one-repository-two-tools) shows the full pattern. After the cutover, when the repository is OpenTofu-only, use the course convention: a `language` block in `versions.tf` (module [02](../02-installation/02-installation.md)).

### Environment Variables and CLI Configuration

OpenTofu kept Terraform's `TF_` names. There are no `TOFU_` aliases for them, so `TOFU_LOG` does nothing.

| Works unchanged in OpenTofu | OpenTofu-only | Gone or different |
|---|---|---|
| `TF_LOG`, `TF_LOG_PATH`, `TF_VAR_*`, `TF_CLI_ARGS(_*)`, `TF_DATA_DIR`, `TF_WORKSPACE`, `TF_INPUT`, `TF_IN_AUTOMATION`, `TF_PLUGIN_CACHE_DIR`, `TF_CLI_CONFIG_FILE`, `TF_REGISTRY_CLIENT_TIMEOUT`, `TF_TOKEN_<host>`, `TF_CLOUD_ORGANIZATION`, `TF_CLOUD_HOSTNAME` | `TF_ENCRYPTION` (encryption config as HCL/JSON), `TF_STATE_PERSIST_INTERVAL`, `TOFU_CPU_PROFILE`, `OPENTOFU_STATEFILE_PROVIDER_ADDRESS_TRANSLATION`, `OPENTOFU_ENFORCE_GPG_VALIDATION` | `TOFU_LOG`, `TOFU_VAR_*` and similar `TOFU_` spellings of `TF_` variables do not exist |

**CLI configuration file.** OpenTofu reads `~/.tofurc` (or `$XDG_CONFIG_HOME/opentofu/tofurc`), and `%APPDATA%\tofu.rc` on Windows. For backward compatibility it also reads `~/.terraformrc` / `terraform.rc`. If both exist, the OpenTofu file wins, and `.terraformrc` is ignored when the XDG directory is used. `TF_CLI_CONFIG_FILE` overrides all of them. Credentials work as before (`credentials "host" {}` blocks or `TF_TOKEN_host`), with one difference: `tofu login` has no default host, so `tofu login` on its own fails with `The login command expects exactly one argument: the host to log in to.` Use `tofu login app.terraform.io` or another hostname.

[↑ Back to TOC](#table-of-contents)

---

## Features That Differ

### OpenTofu-Only Features

The moment a configuration uses one of these, Terraform can no longer run it. That's fine once you've committed to OpenTofu, but **not during the migration window**. The official guide for interdependent configurations says the same: avoid OpenTofu-specific features until everything has moved.

| Feature | Since | Why it blocks rollback | Taught in |
|---|---|---|---|
| State and plan encryption | 1.7 | Terraform can't read encrypted state at all | [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md#state-encryption-basics-opentofu-17), [Module 15](../15-security-and-policy/15-security-and-policy.md) |
| Early evaluation (variables in `backend`, module `source`/`version`, encryption) | 1.8 | Terraform rejects variables in those places | Module 04, Module 09 |
| `.tofu` files | 1.8 | Terraform silently ignores them, so the config it sees is incomplete | [above](#version-constraints-and-tofu-files) |
| Provider `for_each` | 1.9 | Terraform rejects `for_each` in `provider` blocks | Module 03, Module 12 |
| `-exclude`, `-target-file`, `-exclude-file` | 1.9 / 1.10 | CLI only; scripts and CI break | Module 05 |
| OCI registry module/provider sources | 1.10 | Terraform can't install them | — |
| `deprecated` on variables/outputs, `const` variables, `language` block | 1.10 / 1.12 / 1.12 | Unknown arguments/blocks in Terraform | Modules 02, 04 |
| `lifecycle { enabled }`, `lifecycle { destroy = false }`, dynamic `prevent_destroy` | 1.11 / 1.12 | Unknown lifecycle arguments | [Module 12](../12-advanced-patterns/12-advanced-patterns.md#enabled-111) |
| Cross-type `moved` | 1.10 | Terraform before 1.8 rejects it (1.5.7 prints `Resource type mismatch`). From 1.8 it works only where the target provider supports the move: `null_resource` → `terraform_data` fails on 1.8.5 (``Unsupported `moved` across resource types``) and works on 1.9.0 | [Module 12](../12-advanced-patterns/12-advanced-patterns.md#moving-between-resource-types-110) |

Module [17](../17-whats-new-and-upgrades/17-whats-new-and-upgrades.md) lists every feature by release.

### Terraform-Only and Diverged Features

Check for these **before** migrating. Each one either blocks the move or needs a replacement.

| Terraform feature | In OpenTofu | What to do |
|---|---|---|
| `cloud {}` block / `remote` backend with the default `app.terraform.io` | No default hostname | Add `hostname = "app.terraform.io"` (or your TFE host). See [the error](#hostname-is-required-for-the-cloud-backend). |
| HCP Terraform / TFE **remote execution** | Runs Terraform on HashiCorp's side, not OpenTofu | Switch workspaces to local execution, or move state to a self-managed backend or an OpenTofu-capable automation platform. See [Leaving HCP Terraform](#leaving-hcp-terraform-or-the-remote-backend). |
| Sentinel policies, run tasks, cost estimation (HCP/TFE) | Not part of the CLI | Policy as code in CI with OPA/Conftest ([Module 15](../15-security-and-policy/15-security-and-policy.md)) |
| Terraform Stacks (`terraform stacks`, HCP-only) | No equivalent | Keep separate root modules and orchestrate them in CI. Stacks must stay on Terraform until redesigned. |
| `action` blocks and `terraform query` / list resources in `*.tfquery.hcl` (Terraform 1.14+) | Not supported: `Blocks of type "action" are not expected here.` | Remove them and use provisioners, `terraform_data`, or CI steps |
| `terraform_remote_state` reading an HCP workspace | Needs `hostname` in its `config` and a token | Add `hostname`; authenticate with `tofu login <host>` or `TF_TOKEN_<host>`. Migrate in dependency order ([below](#interdependent-configurations)). |
| Ephemeral resources/values (Terraform 1.10), write-only attributes (1.11) | OpenTofu 1.11+ | Fine on OpenTofu 1.13. Test any config written for newer Terraform behaviour with a plan. |
| `import` with `identity` (Terraform 1.12) | OpenTofu 1.12+ | Fine on 1.13 |
| `terraform test` | `tofu test` reads `.tftest.hcl` files, and also OpenTofu-only `.tofutest.hcl` files | Run the suite under `tofu test`. Check `mock_provider`/`override_*` usage, which differs between the tools ([Module 11](../11-testing/11-testing.md)). |
| Explicit `registry.terraform.io/...` provider sources | Honoured literally | Switch to the short form if everything should come from the OpenTofu registry |

Features that Terraform adds after the time of writing will not be in OpenTofu automatically. Check the newest Terraform release notes against the [OpenTofu changelog](https://github.com/opentofu/opentofu/blob/main/CHANGELOG.md) before you migrate a configuration written for a recent Terraform.

[↑ Back to TOC](#table-of-contents)

---

## The Migration Runbook

```mermaid
flowchart TD
    A[Inventory: Terraform version, providers, modules, backends, CI, Terraform-only features] --> B{Blockers?<br/>Stacks, remote execution,<br/>Sentinel, actions, missing providers}
    B -- yes --> B1[Replace or exclude this root module] --> A
    B -- no --> C[Upgrade Terraform to the latest patch<br/>terraform plan shows no changes]
    C --> D["Back up state<br/>terraform state pull > backup.tfstate<br/>plus backend versioning / snapshot"]
    D --> E[Freeze applies: lock the pipeline / workspace]
    E --> F[Install OpenTofu 1.13.x<br/>tofu init]
    F --> G{tofu plan:<br/>No changes?}
    G -- no --> R[Stop. Do not apply.<br/>Investigate or roll back]
    G -- yes --> H[tofu apply: no-op<br/>state now written by OpenTofu]
    H --> I[Small real change with tofu plan / apply]
    I --> J[Switch CI to tofu, commit the rewritten lock file]
    J --> K[Team rollout: docs, editor, hooks, version pins]
    K --> L[Soak period: avoid OpenTofu-only features]
    L --> M[Adopt OpenTofu-only features:<br/>encryption = point of no return]
    R --> D2[Restore backup state + Terraform lock file<br/>terraform init / plan]
```

### Pre-flight

1. **Inventory each root module.** Note the Terraform version, backend, providers (with namespaces), module sources, `terraform_remote_state` consumers, and anything from [Terraform-Only and Diverged Features](#terraform-only-and-diverged-features). These two commands find most problems:

   ```bash
   grep -rnE 'registry\.terraform\.io|app\.terraform\.io|^\s*cloud\s*\{|backend\s+"remote"' --include='*.tf' .
   grep -rnE '^\s*(action|list)\s+"' --include='*.tf' --include='*.tfquery.hcl' .
   ```

2. **Upgrade Terraform** to the latest patch of your minor version, and run `terraform plan` until it shows `No changes.` Never migrate with pending changes. If a plan after the switch shows changes, you can't tell which tool caused them.
3. **Back up the state.** Use the tool that currently owns it:

   ```bash
   terraform state pull > "backup-$(date -u +%Y-%m-%dT%H-%M-%SZ).tfstate"
   ```

   Also turn on versioning or snapshots on the backend (S3 bucket versioning, for example), and **test the restore once**. Keep a copy of the Terraform lock file as well.
4. **Freeze applies.** Lock the workspace or pause the pipeline so nobody runs Terraform against the same state during the switch.

### Cutover

```bash
tofu version                 # OpenTofu v1.13.12
tofu init                    # lock file remap warning is expected
tofu plan                    # must say: No changes.
tofu apply                   # no-op, but rewrites the state (version + provider addresses)
```

- Use `tofu init -upgrade` only when the lock file can't be kept (third-party providers on old OpenTofu, or a provider version missing from the OpenTofu registry). It changes provider versions, so read the plan twice.
- If the plan shows changes, compare with the last Terraform plan. Any difference is a migration bug: stop and roll back. Don't "fix it forward" during the cutover.
- Then make one small real change (a tag, a description) and run plan and apply to prove the new pipeline end to end.

### CI Switch and Team Rollout

Replace the setup step and the binary name. For GitHub Actions (module [10](../10-cicd-integration/10-cicd-integration.md) has the full pipeline):

```yaml
- uses: opentofu/setup-opentofu@v2
  with:
    tofu_version: 1.13.12
    tofu_wrapper: false
- run: tofu init -input=false
- run: tofu plan -input=false -out=tfplan
```

Checklist for the rest of the team:

- Pin the version everywhere: CI, `.tool-versions`/`.opentofu-version` for tofuenv/asdf, container images (`ghcr.io/opentofu/opentofu:1.13.12-minimal` as a build stage, see module 02).
- Editor: the OpenTofu VS Code extension / `tofu-ls`.
- Pre-commit hooks and wrappers: replace `terraform fmt` / `terraform validate` with `tofu`. A shell alias `terraform=tofu` hides problems, so don't rely on one.
- Docs and runbooks: replace `terraform` commands and links to Terraform docs where behaviour differs.
- Plugin cache: OpenTofu can share `TF_PLUGIN_CACHE_DIR`, but cached binaries are keyed by registry host, so the cache fills up again from `registry.opentofu.org`.

### Leaving HCP Terraform or the `remote` Backend

HCP Terraform (and Terraform Enterprise) can act as a plain state store or as a remote runner. Remote runs execute Terraform on HashiCorp's side, so to run OpenTofu you either set the workspace to **local execution** (HCP keeps the state, and `tofu` with `cloud { hostname = "app.terraform.io" ... }` runs locally or in your CI), or you move the state to a backend you operate. The steps for moving it (not runnable offline):

1. With Terraform, while the `cloud` block is still in place, pull each workspace's state and keep the files:

   ```bash
   terraform workspace select shop-prod
   terraform state pull > shop-prod.tfstate
   ```

2. Lock the HCP workspace so nothing else writes to it.
3. Replace the `cloud {}` / `backend "remote"` block with the new backend (for example `s3` with `use_lockfile = true`, see module [09](../09-backends-and-remote-state/09-backends-and-remote-state.md#backend-migration)).
4. `tofu init`, then push the saved state into the new backend and verify:

   ```bash
   tofu init
   tofu state push shop-prod.tfstate
   tofu plan          # No changes.
   ```

   For multiple workspaces, `tofu workspace new <name>` and push into each one. The OpenTofu docs describe migrating *into* the cloud backend interactively, but not *out of* it. `state pull`/`state push` works with every backend, so use that.
5. Move variables and secrets that lived in HCP workspace variables into your CI secret store or `TF_VAR_*`.
6. Replace Sentinel with OPA/Conftest checks on `tofu show -json` (module [15](../15-security-and-policy/15-security-and-policy.md)), and repoint `terraform_remote_state` consumers at the new backend.
7. Keep the HCP workspace locked, not deleted, until the soak period is over. It is your rollback.

### Rollback Plan

Write the rollback down before you start. The basic version, from the official guide:

1. Stop running OpenTofu against the configuration.
2. Back up the current state again.
3. Restore the Terraform lock file, and restore state from the pre-migration backup **if nothing changed since**. Otherwise keep the newer state and run `terraform state replace-provider registry.opentofu.org/<ns>/<name> registry.terraform.io/<ns>/<name>` for each provider.
4. `terraform init`, then `terraform plan` (no changes), then a no-op `terraform apply`.

Real output from the lab: Terraform 1.5.7 on the replaced-provider state gives `No changes. Your infrastructure matches the configuration.`

Rollback **stops being cheap** when any of these happen:

| Event | Effect on Terraform | Undo |
|---|---|---|
| OpenTofu-only syntax in the config | `Unsupported block type`, unknown arguments | Revert the commits |
| Cross-type `moved` applied (for example `null_resource` → `terraform_data`) | Terraform < 1.8: `Resource type mismatch`; Terraform 1.8: ``Unsupported `moved` across resource types`` (`terraform_data` accepts the move from 1.9) | Revert and restore the pre-move state |
| **State encryption enabled** | State is unreadable (`does not have a "version" attribute`) | Only OpenTofu can decrypt it again (swap `method`/`fallback`, apply). Without the key, the state is gone for good |
| Real changes applied with OpenTofu after the backup | The restored backup is stale | Use `replace-provider` on the current state, not the backup |

Treat **enabling encryption as the point of no return** and schedule it after the soak period.

[↑ Back to TOC](#table-of-contents)

---

## Hands-On Migration Lab

[`examples/terraform-project/`](examples/terraform-project/) is a small Terraform 1.5-style project with a **real** Terraform 1.5.7 state (`legacy-state.json`) and lock file. [`examples/README.md`](examples/README.md) walks through it step by step with full outputs. In short:

```bash
LAB="$(mktemp -d)/lab"; cp -r examples/terraform-project "$LAB"; cd "$LAB"
cp legacy-state.json terraform.tfstate
cp terraform.tfstate pre-tofu.tfstate.json
cp .terraform.lock.hcl terraform-lock.hcl.orig
tofu init      # lock entries rewritten to registry.opentofu.org, versions kept
tofu plan      # No changes.
tofu apply     # 0 added, 0 changed, 0 destroyed; state now says 1.13.12
```

```
random_id.suffix: Refreshing state... [id=MLcHbw]
random_pet.app: Refreshing state... [id=shop-becoming-ringtail]
null_resource.release: Refreshing state... [id=2093461834254994226]

No changes. Your infrastructure matches the configuration.
```

Then the exercises continue with the same lab directory: the rollback rehearsal (Exercise 1), the `null_resource` → `terraform_data` refactor (Exercise 2), and encryption (Exercise 3).

The repository ignores `*.tfstate`, so the state is shipped as `legacy-state.json`, and the course checker plans the directory from an empty state. The project keeps its Terraform-style `required_version`, which the checker allows only for `terraform-project*` directories in this module.

[↑ Back to TOC](#table-of-contents)

---

## Mixed Estates and Coexistence

Large estates don't switch in one day. For weeks or months, some root modules run on Terraform, some on OpenTofu, and shared modules must work with both.

### One Repository, Two Tools

[`examples/terraform-project-dual/`](examples/terraform-project-dual/) shows the pattern:

```hcl
# versions.tf: read only by Terraform (OpenTofu skips it because versions.tofu exists)
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    random = { source = "hashicorp/random", version = "~> 3.5" }
    null   = { source = "hashicorp/null", version = "~> 3.2" }
  }
}
```

```hcl
# versions.tofu: read only by OpenTofu, so it repeats required_providers
language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  required_providers {
    random = { source = "hashicorp/random", version = "~> 3.5" }
    null   = { source = "hashicorp/null", version = "~> 3.2" }
  }
}
```

Verified behaviour:

- Terraform 1.5.7 with `versions.tofu` present: `Success! The configuration is valid.` (it never reads the file).
- Terraform 1.5.7 with the same `language` block in a `.tf` file: `Blocks of type "language" are not expected here.`, so the `language` block must stay in `.tofu` files while Terraform still reads the repository.
- A shared module that must support OpenTofu 1.8–1.11 too puts `terraform { required_version = ">= 1.8.0" }` in `versions.tofu` instead of the `language` block.
- Provider sources in short form (`hashicorp/random`) resolve to each tool's own registry.

The same trick works for any file. A `main.tofu` next to `main.tf` can hold an OpenTofu-only variant (provider `for_each`, `enabled`), while Terraform keeps reading `main.tf`. Keep such pairs rare and short-lived, because every pair is two copies to maintain.

### Lock File Ping-Pong

Both tools write `.terraform.lock.hcl`, and they disagree about it. Real sequence from this module:

```
# after tofu init
provider "registry.opentofu.org/hashicorp/null" {
provider "registry.opentofu.org/hashicorp/random" {

# after terraform init (1.17.3) on that file: it adds its own entries and keeps the others
provider "registry.opentofu.org/hashicorp/null" {
provider "registry.opentofu.org/hashicorp/random" {
provider "registry.terraform.io/hashicorp/null" {
provider "registry.terraform.io/hashicorp/random" {

# after tofu init on that file: the registry.terraform.io entries are dropped again
provider "registry.opentofu.org/hashicorp/null" {
provider "registry.opentofu.org/hashicorp/random" {
```

Every run by the other tool produces a lock-file diff. Practical options:

- **Each root module is owned by one tool.** Its lock file is that tool's, and CI fails if someone commits the other tool's entries.
- **Shared modules don't commit a lock file.** Lock files belong to root modules anyway.
- For a root module tested by both tools in CI, run the second tool on a throwaway copy, or don't commit its lock-file changes.

### Running Both Tools in CI

During the transition, a matrix job catches drift between the tools early. Both tools plan against the same state read-only (`-lock=false` is acceptable for a read-only plan; never apply from both).

The committed lock file belongs to the owning tool (here OpenTofu), so only that job runs `init -lockfile=readonly`. The other tool can't use the file as it is: as [Lock File Ping-Pong](#lock-file-ping-pong) shows, it has to add its own provider entries, and `-lockfile=readonly` would make its `init` fail. Its job therefore runs a normal `init` on the throwaway CI checkout, and those lock-file changes are never committed:

```yaml
jobs:
  plan:
    strategy:
      fail-fast: false
      matrix:
        include:
          - tool: tofu        # owner: the committed lock file must already match
            lockfile: -lockfile=readonly
          - tool: terraform   # secondary: may add its own entries; never committed
            lockfile: ""
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - if: matrix.tool == 'tofu'
        uses: opentofu/setup-opentofu@v2
        with: { tofu_version: 1.13.12, tofu_wrapper: false }
      - if: matrix.tool == 'terraform'
        uses: hashicorp/setup-terraform@v4
        with: { terraform_version: 1.5.7, terraform_wrapper: false }
      - run: ${{ matrix.tool }} init -input=false ${{ matrix.lockfile }}
      - run: ${{ matrix.tool }} plan -input=false -lock=false -detailed-exitcode
```

`-detailed-exitcode` returns 2 when there are changes, so a job fails as soon as either tool wants to change something. Only one tool, the owner, has an apply job. A shared state may only be written by one tool: once OpenTofu applies, the Terraform job fails on the provider addresses. That failure is your signal to retire the Terraform job.

### Interdependent Configurations

When root modules read each other with `terraform_remote_state`, the official guide says: **migrate bottom-up**, the consumers (leaf configurations nobody reads from) first and the producers last.

```mermaid
flowchart LR
    N["network<br/>producer<br/>step 3: migrate last"] --> A["app-a<br/>step 2"]
    N --> B["app-b<br/>step 2"]
    A --> M["monitoring<br/>leaf consumer<br/>step 1: migrate first"]
```

The reason: OpenTofu reads Terraform-written state without problems, but a Terraform consumer reading OpenTofu-written state is the risky direction. It works for outputs today, but a producer that turns on encryption locks out every Terraform consumer. Map the graph first (`grep -rn terraform_remote_state`), back up every state, and don't enable encryption on a producer until all its consumers run OpenTofu with the matching `remote_state_data_sources` encryption config.

[↑ Back to TOC](#table-of-contents)

---

## Common Migration Errors

All outputs below are real.

### Provider Not in the OpenTofu Registry

```
Error: Failed to query available provider packages

Could not retrieve the list of available versions for provider
examplecorp/widget: provider registry registry.opentofu.org does not have a
provider named registry.opentofu.org/examplecorp/widget
...
If you believe this provider is missing from the registry, please submit a
issue on the OpenTofu Registry
https://github.com/opentofu/registry/issues/new/choose
```

**Fix:** check the exact namespace on [search.opentofu.org](https://search.opentofu.org). If the provider is missing, request it, use a provider mirror, or (as a stop-gap) use the full `registry.terraform.io/...` source address. The official guide says: roll back, confirm the code works with Terraform, then file the registry issue. The same applies to `Module not found`.

### Hostname Is Required for the Cloud Backend

```
Initializing cloud backend...

Error: Hostname is required for the cloud backend

OpenTofu does not provide a default "hostname" attribute, so it must be set
to the hostname of the cloud backend.
```

The `remote` backend fails the same way (`Hostname is required for the remote backend`). **Fix:** add `hostname = "app.terraform.io"` (or your TFE hostname) to the block, and authenticate with `tofu login app.terraform.io` or `TF_TOKEN_app_terraform_io`.

### Terraform Cannot Load OpenTofu Provider Addresses

Terraform 1.5.7 run against a state OpenTofu has written:

```
Error: Failed to load plugin schemas

Error while loading schemas for plugin components: 2 problems:

- Failed to obtain provider schema: Could not load the schema for provider
registry.opentofu.org/hashicorp/null: failed to instantiate provider
"registry.opentofu.org/hashicorp/null" to obtain schema: unavailable provider
"registry.opentofu.org/hashicorp/null".
```

Terraform 1.17.3 says it differently:

```
Error: Missing required provider

This state requires provider registry.opentofu.org/hashicorp/random, but that
provider isn't available.
```

**Fix:** `terraform state replace-provider registry.opentofu.org/hashicorp/<name> registry.terraform.io/hashicorp/<name>` for each provider, or restore the pre-migration backup ([Rollback Plan](#rollback-plan)).

### Resource Type Mismatch on Rollback

Terraform 1.5.7 with a configuration that contains a cross-type `moved` block:

```
Error: Resource type mismatch

This statement declares a move from null_resource.release to
terraform_data.release, which is a resource of a different type.
```

**Fix:** none on that Terraform version. Revert the refactor and restore the pre-move state. This is why refactors wait until after the soak period.

### Unsupported Block Type

The same error in both directions. OpenTofu 1.13.12 with a Terraform 1.14 `action` block:

```
Error: Unsupported block type

  on main.tf line 3:
   3: action "local_command" "hello" {

Blocks of type "action" are not expected here.
```

Terraform 1.5.7 with an OpenTofu `language` block in a `.tf` file:

```
Error: Unsupported block type

  on lang.tf line 1:
   1: language {

Blocks of type "language" are not expected here.
```

**Fix:** remove the other tool's feature, or move OpenTofu-only blocks into `.tofu` files while Terraform still reads the directory.

### Encrypted State Read by the Wrong Tool

Terraform 1.5.7 on an encrypted state:

```
Error: Error acquiring the state lock

Error message: Unsupported state file format: The state file does not have a
"version" attribute, which is required to identify the format version.
```

OpenTofu without the encryption configuration (someone deleted `encryption.tofu`):

```
Error message: failed to write backup file: Unsupported state file format:
This state file is encrypted and can not be read without an encryption
configuration
```

OpenTofu with the wrong passphrase:

```
Error message: failed to write backup file: decryption failed for all
provided methods
attempted decryption failed for state: decryption failed: cipher: message
authentication failed
```

**Fix:** use OpenTofu with the right key. To hand the state back to Terraform, decrypt it first with OpenTofu (`method = method.unencrypted.migrate` plus `fallback { method = method.aes_gcm.<name> }`, then apply), then follow the rollback steps.

### A Version Constraint That Does Nothing

This one produces no error, which is the problem. A migrated repository's `versions.tf` still says `required_version = "~> 1.5.0"`, and OpenTofu 1.13 runs anyway, because since 1.12 it ignores `required_version` in `.tf` files. Teammates on an old OpenTofu are not stopped either. **Fix:** after the cutover, replace it with a `language { compatible_with { opentofu = ">= 1.13.0" } }` block, or use a `versions.tofu` while Terraform still reads the directory ([Version Constraints and `.tofu` Files](#version-constraints-and-tofu-files)).

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/). All three exercises work on a copy of [`examples/terraform-project/`](examples/terraform-project/) made as shown in [Hands-On Migration Lab](#hands-on-migration-lab).

### Exercise 1 — Easy: Dry-Run Migration and Rollback Rehearsal

1. Make the lab copy, take both backups (state and lock file), and run `tofu init`, `tofu plan` and `tofu apply`.
2. Use `diff` to compare the original and rewritten lock files. What changed, and what didn't?
3. Use `jq -S 'del(.serial)'` and `diff` to compare the state before and after. List every difference.
4. Write down the two ways to hand this state back to Terraform 1.5.7, and when each is safe. Optional: prove one with Terraform in a Podman container (see [`examples/README.md`](examples/README.md#step-4--rollback-rehearsal-optional-needs-podman)).
5. Name three things that would make step 4 impossible or harder.

### Exercise 2 — Medium: Retire `null_resource` with `moved`

1. Replace `null_resource.release` with `terraform_data.release` (`triggers` becomes `triggers_replace`) and fix the output that refers to it.
2. Add a `moved` block so that the existing object is adopted, not replaced. `tofu plan` must show `has moved to` and `0 to add, 0 to change, 0 to destroy`.
3. Remove `hashicorp/null` from `required_providers` after applying, and show that it is gone from the lock file after `tofu init`.
4. The repository is now OpenTofu-only: replace Terraform's `required_version` with the `language` block.
5. Explain why this step makes rolling back to Terraform 1.5.7 harder, and what Terraform 1.5.7 prints.

### Exercise 3 — Hard: The Point of No Return

1. Add PBKDF2 + AES-GCM state encryption **in a `.tofu` file**, with an `unencrypted` fallback so the existing plaintext state can be read. Take the passphrase from a sensitive variable set via `TF_VAR_state_passphrase`.
2. Apply, and show that the state file is now encrypted.
3. Show (or describe from the module's outputs) what Terraform, OpenTofu without the encryption config, and OpenTofu with a wrong passphrase each print.
4. Finish the migration properly: remove the `unencrypted` method and fallback, add `enforced = true`.
5. Write a three-line rollback note for your team: how to make the state readable by Terraform again, and what happens if the passphrase is lost.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. You run `tofu init` in a Terraform 1.7 project and see "Dependency lock file entries automatically updated". What was rewritten, and what was kept?
   <details><summary>Answer</summary>The provider addresses (<code>registry.terraform.io/hashicorp/*</code> → <code>registry.opentofu.org/hashicorp/*</code>) and their hashes were rewritten. The selected versions and constraints were kept. This applies only to providers the OpenTofu project republishes (OpenTofu 1.10+), not to third-party namespaces.</details>

2. After a successful no-op `tofu apply`, a colleague runs `terraform plan` (Terraform 1.5.7) and gets "Failed to load plugin schemas … registry.opentofu.org/hashicorp/null". Why, and what are the two fixes?
   <details><summary>Answer</summary>OpenTofu rewrote the provider addresses in state to <code>registry.opentofu.org</code>, and Terraform can't install those. Either restore the pre-migration backup (safe only if nothing changed since), or run <code>terraform state replace-provider registry.opentofu.org/hashicorp/null registry.terraform.io/hashicorp/null</code> (and the same for every provider) on the current state.</details>

3. A shared module has `versions.tf` with `required_version = ">= 1.6.0"` and must work with Terraform and with OpenTofu 1.10–1.13. Where does OpenTofu's constraint go?
   <details><summary>Answer</summary>In <code>versions.tofu</code>, as <code>terraform { required_version = ">= 1.10.0" }</code>, with the <code>required_providers</code> repeated, because a <code>.tofu</code> file hides the same-named <code>.tf</code> file. Not as a <code>language</code> block, because OpenTofu 1.10/1.11 don't know it. Terraform never reads <code>.tofu</code> files, and OpenTofu 1.12+ would ignore <code>required_version</code> in <code>versions.tf</code> anyway.</details>

4. Your team wants to migrate a workspace that uses HCP Terraform with remote execution and Sentinel policies. What has to change besides the binary?
   <details><summary>Answer</summary>Remote runs execute Terraform, so either switch the workspace to local execution (HCP stays a state store; the <code>cloud</code> block needs an explicit <code>hostname</code>), or pull the state with <code>terraform state pull</code>, move it to a self-managed backend and push it with <code>tofu state push</code>. Sentinel has to be replaced, for example with OPA/Conftest on <code>tofu show -json</code> in CI. Workspace variables move to CI secrets or <code>TF_VAR_*</code>.</details>

5. Which of these closes the door to Terraform the hardest: provider `for_each`, a `.tofu` file, a cross-type `moved`, or state encryption? Why?
   <details><summary>Answer</summary>State encryption. The others are configuration changes you can revert in Git, plus a state restore for <code>moved</code>. Encrypted state can't be read by Terraform at all. Only OpenTofu with the key can decrypt it, and without the key the state is lost.</details>

6. Why should root modules connected by `terraform_remote_state` be migrated consumers-first?
   <details><summary>Answer</summary>OpenTofu reads Terraform-written state reliably, while a Terraform consumer reading OpenTofu-written state is the risky direction (and impossible once the producer encrypts its state). Migrating leaves first means no Terraform configuration ever depends on OpenTofu-written state.</details>

7. A colleague sets `TOFU_LOG=DEBUG` and sees no debug output. Why?
   <details><summary>Answer</summary>OpenTofu kept Terraform's variable names: logging is <code>TF_LOG</code>/<code>TF_LOG_PATH</code>. There are no <code>TOFU_</code> aliases for the <code>TF_</code> variables. Only a few OpenTofu-specific variables use a <code>TOFU_</code>/<code>OPENTOFU_</code> prefix.</details>

8. `tofu plan` after `tofu init` shows two resources to update in place. What do you do?
   <details><summary>Answer</summary>Don't apply. Compare with the last clean Terraform plan, check whether provider versions changed (for example after <code>-upgrade</code> or a missing lock file), and look for Terraform-only features or explicit <code>registry.terraform.io</code> sources. If you can't explain the diff, roll back and investigate. Never fix it forward during the cutover.</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [Migrating to OpenTofu](https://opentofu.org/docs/intro/migration/) and the [Migration Guide](https://opentofu.org/docs/intro/migration/migration-guide/): the official steps and rollback
- [Migrating interdependent configurations](https://opentofu.org/docs/intro/migration/multiple-configurations/): bottom-up order for `terraform_remote_state`
- [Per-version guides (1.9 docs)](https://opentofu.org/docs/v1.9/intro/migration/terraform-1.5-or-lower/): the historical Terraform 1.5–1.9 paths
- [Version constraints and the `language` block](https://opentofu.org/docs/language/settings/) and [`.tofu` files](https://opentofu.org/docs/language/files/)
- [Dependency lock file](https://opentofu.org/docs/language/files/dependency-lock/)
- [`tofu state replace-provider`](https://opentofu.org/docs/cli/commands/state/replace-provider/)
- [State and plan encryption](https://opentofu.org/docs/language/state/encryption/)
- [Refactoring with `moved`](https://opentofu.org/docs/language/modules/develop/refactoring/)
- [Cloud backend](https://opentofu.org/docs/cli/cloud/) and [`remote` backend](https://opentofu.org/docs/language/settings/backends/remote/)
- [CLI configuration file](https://opentofu.org/docs/cli/config/config-file/) and [environment variables](https://opentofu.org/docs/cli/config/environment-variables/)
- [Upgrading OpenTofu](https://opentofu.org/docs/intro/upgrading/): the step after migration
- [OpenTofu manifesto](https://opentofu.org/manifesto/) and [OpenTofu on GitHub](https://github.com/opentofu/opentofu): background and license

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| Licensing | Terraform 1.6+ is BUSL; OpenTofu forked the MPL-2.0 code (LF 2023-09-20, GA 2024-01-10, CNCF Sandbox 2025) |
| Migration path | Latest patch of your Terraform minor → clean plan → backup → current OpenTofu; per-version guides only up to Terraform 1.9 |
| State | Format v4, read unchanged; the first write changes `terraform_version` and provider addresses |
| Registry | Short sources resolve to `registry.opentofu.org`; full `registry.terraform.io/...` sources are honoured literally |
| Lock file | 1.10+ remaps HashiCorp-namespace entries, keeps versions, replaces hashes; commit it with the CI switch |
| Constraints | 1.12+ ignores `required_version` in `.tf`; use a `language` block, or `versions.tofu` while Terraform still reads the repo |
| `TF_` variables | Kept as-is, no `TOFU_` aliases; `.tofurc` wins over `.terraformrc` |
| Blockers | Remote execution, Sentinel, Stacks, `action`/`query`, providers missing from the registry |
| Runbook | Inventory → upgrade → backup → freeze → init/plan/no-op apply → small change → CI → soak |
| Rollback | Restore backup or `state replace-provider`; encryption is the point of no return |
| Coexistence | One owner per state, `.tofu` overrides, lock-file ping-pong, migrate `remote_state` consumers first |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 17 — What's New and Upgrades](../17-whats-new-and-upgrades/17-whats-new-and-upgrades.md)**

Now that you're on OpenTofu, stay current: every feature from 1.6 to 1.13 by release, and how to upgrade between OpenTofu versions safely.


[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
