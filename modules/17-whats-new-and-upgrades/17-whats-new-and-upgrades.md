<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 17 — What's New & Upgrading OpenTofu

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Intermediate-yellow?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-90%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
- [Release Cadence and Support](#release-cadence-and-support)
  - [Version Numbers and Patch Releases](#version-numbers-and-patch-releases)
  - [How Long a Series Is Supported](#how-long-a-series-is-supported)
  - [Reading a Changelog](#reading-a-changelog)
  - [Release Timeline](#release-timeline)
- [OpenTofu 1.6 (Baseline)](#opentofu-16-baseline)
- [OpenTofu 1.7](#opentofu-17)
- [OpenTofu 1.8](#opentofu-18)
  - [Try It: Early Evaluation](#try-it-early-evaluation)
- [OpenTofu 1.9](#opentofu-19)
  - [Try It: Provider for_each](#try-it-provider-for_each)
  - [Try It: -exclude](#try-it--exclude)
- [OpenTofu 1.10](#opentofu-110)
  - [Try It: deprecated](#try-it-deprecated)
  - [Try It: Short-Circuit Evaluation](#try-it-short-circuit-evaluation)
- [OpenTofu 1.11](#opentofu-111)
  - [Try It: Ephemeral Variables](#try-it-ephemeral-variables)
  - [Try It: enabled](#try-it-enabled)
- [OpenTofu 1.12](#opentofu-112)
  - [Try It: destroy = false](#try-it-destroy--false)
  - [Try It: const and the language Block](#try-it-const-and-the-language-block)
  - [Try It: -json-into](#try-it--json-into)
- [OpenTofu 1.13](#opentofu-113)
  - [Try It: convert and assume Functions](#try-it-convert-and-assume-functions)
- [Feature Detection Matrix](#feature-detection-matrix)
- [Upgrade Runbook](#upgrade-runbook)
  - [The Runbook at a Glance](#the-runbook-at-a-glance)
  - [Step by Step](#step-by-step)
  - [Rolling Back](#rolling-back)
- [Upgrade Gotchas](#upgrade-gotchas)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Replace count with enabled](#exercise-1--easy-replace-count-with-enabled)
  - [Exercise 2 — Medium: Deprecate a Module Input](#exercise-2--medium-deprecate-a-module-input)
  - [Exercise 3 — Hard: An Upgrade Pre-Flight Script](#exercise-3--hard-an-upgrade-pre-flight-script)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

OpenTofu has shipped a new minor release every three to six months, and each one adds language features, CLI options and, now and then, a breaking change. Earlier modules teach each feature where it belongs. This module puts them in order, release by release, so you can answer two practical questions: *"Which OpenTofu version do I need for this?"* and *"What do I check before I upgrade?"*

**Learning objectives.** By the end of this module you will be able to:

- Explain how OpenTofu numbers, releases and supports its versions, and where to find the support end date of a series
- Name the headline features of every release from 1.7 to 1.13 and the module of this course that teaches each one
- Look up the minimum OpenTofu version a configuration needs, and declare it with the `language` block (1.12+)
- Upgrade OpenTofu safely: pin, bump, review the lock file, require a no-op plan, back up state and roll back if needed
- Recognise the upgrade traps of recent releases: `base64gzip()`, WinRM, `required_version`, platform minimums, S3 locking and others

**Prerequisites:**

- Modules 01–14 completed; [Module 16](../16-migrating-from-terraform/16-migrating-from-terraform.md) helps if you are coming from Terraform
- OpenTofu 1.13 installed (`tofu version`), or the course container from [Module 02](../02-installation/02-installation.md#container-image)

Each OpenTofu-only feature has a small runnable example in [`examples/`](examples/) (see [`examples/README.md`](examples/README.md)). Every output shown below was produced with OpenTofu 1.13.12 and `hashicorp/local` 2.9.1, unless it says otherwise. Comparisons with older releases used the official `ghcr.io/opentofu/opentofu:1.12.14-minimal` and `:1.9.4-minimal` images.

[↑ Back to TOC](#table-of-contents)

---

## Release Cadence and Support

### Version Numbers and Patch Releases

OpenTofu uses `MAJOR.MINOR.PATCH` numbers. Every minor version (1.7, 1.8, …) starts a **release series**. New features land only in a new minor version. Patch releases (`1.13.1`, `1.13.2`, …) carry bug fixes and security fixes, and only rarely a behaviour change.

The project's `RELEASE.md` is explicit that there is no calendar: *"We do not currently have a fixed release cycle."* In practice, the minor releases since 1.6 have come out every three to six months (see the [timeline](#release-timeline)). Two details of the numbering are worth knowing:

- There was never an OpenTofu 1.5. The first stable release was **1.6.0**, because OpenTofu forked from Terraform 1.5 and continued the numbering.
- A patch number can be skipped. The 1.13 changelog lists 1.13.3 to 1.13.7 as *"skipped due to issues in the release process"*, so 1.13.2 was followed directly by 1.13.8.

### How Long a Series Is Supported

There is no fixed support length either. `RELEASE.md` says *"The support period will be documented in CHANGELOG.md for the corresponding version"*, and that the length depends on the support period of the Go release and of the other dependencies it is built with. So the first line of each series' changelog is the authority:

| Series | Released | Latest patch (2026-12-19) | Supported until |
|---|---|---|---|
| 1.13.x | 2026-09-30 | 1.13.12 (2026-12-17) | **2027-08-01** |
| 1.12.x | 2026-05-14 | 1.12.14 | **2027-02-01** |
| 1.11.x | 2025-12-09 | 1.11.14 ("final patch release planned") | 2026-08-01 (ended) |
| 1.10.x | 2025-06-24 | 1.10.10 | out of support |
| 1.9.x | 2025-01-09 | 1.9.4 | out of support |
| 1.8.x | 2024-07-29 | 1.8.11 | out of support |
| 1.7.x | 2024-04-30 | 1.7.10 | out of support |
| 1.6.x | 2024-01-10 | 1.6.3 | out of support |

As a rule of thumb, two series are supported at a time: the current one and the one before it. The version selector on opentofu.org shows the same two (`v1.13.x`, `v1.12.x`) plus `Development`. If you are on 1.11 or older, you get no more security fixes. 1.13.12 and 1.12.14 both fixed GHSA-6v8p-grxf-g7q5 and several CVEs, for example.

### Reading a Changelog

Every series has its own `CHANGELOG.md` on its release branch, linked from each GitHub release. Each version has the same headings, and they matter in this order for an upgrade:

| Heading | What to do with it |
|---|---|
| **UPGRADE NOTES** / **BREAKING CHANGES** | Read every line. These are the changes that can break your configuration, your pipeline or your platform. |
| **SECURITY ADVISORIES** | Decide how soon you must take the patch. |
| **EXPERIMENTS** | Note them, but don't use them in production; they can change in a patch release. |
| **ENHANCEMENTS** | New features. Usually safe, but some change the plan output, for example `replace_triggered_by` in 1.12. |
| **BUG FIXES** | Scan for anything you rely on. A "fix" can be a breaking change for you (see the 1.13.11 note below). |

Patch releases can contain breaking changes too. Two examples from this course's timeframe:

- **1.11.4** made modules with nested provider configurations reject `enabled`, as they already rejected `count`, `for_each` and `depends_on`.
- **1.13.11 / 1.12.13** made the `ssh` connection use `bastion_host_key` correctly instead of `host_key`. The changelog flags it: *"This change can be considered also a breaking change for those that use `host_key` and bastion configurations."*

So read the notes of **every version between yours and the target**, not just the `.0` release.

### Release Timeline

```mermaid
timeline
    title OpenTofu release series
    2023-09-20 : OpenTofu announced under the Linux Foundation
    2024-01-10 : 1.6 first stable release : tofu test, OpenTofu registry
    2024-04-30 : 1.7 state and plan encryption : removed block, provider functions
    2024-07-29 : 1.8 early evaluation : .tofu files, test mocks
    2025-01-09 : 1.9 provider for_each : -exclude
    2025-06-24 : 1.10 OCI registries : deprecated, S3 use_lockfile
    2025-12-09 : 1.11 ephemeral values : enabled meta-argument
    2026-05-14 : 1.12 language block, const : destroy = false, dynamic prevent_destroy
    2026-09-30 : 1.13 convert and assume functions : WinRM fails at apply
```

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu 1.6 (Baseline)

1.6.0 (2024-01-10) is where this course's version history starts. It was a fork of Terraform 1.5 with these changes:

- **`tofu test`** became generally available ([Module 11](../11-testing/11-testing.md)), and OpenTofu got its own registry, `registry.opentofu.org`.
- The **default provider namespace** changed from `hashicorp` to `opentofu` for providers without an explicit `source`. Provider addresses for `registry.terraform.io` in state are treated as `registry.opentofu.org`, so state from Terraform works unchanged ([Module 16](../16-migrating-from-terraform/16-migrating-from-terraform.md)).
- The `cloud` and `remote` backends, and `tofu login`/`logout`, need an explicit hostname: there is no default service.
- The **S3 backend** moved to the AWS SDK v2. It gained an `assume_role` block, and `use_path_style` replaced `force_path_style`.
- Telemetry (checkpoint calls) was removed. `OPENTOFU_ENFORCE_GPG_VALIDATION` makes provider signature checks mandatory.

Everything later in this module assumes at least 1.6.

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu 1.7

**Released 2024-04-30.** The first release with a feature Terraform does not have.

**Headline features:**

- **State and plan encryption.** The `encryption` block encrypts state and plan files client-side with `aes_gcm`. Keys come from `pbkdf2` (a passphrase), `aws_kms`, `gcp_kms` or `openbao`. → [Module 05](../05-state-management/05-state-management.md#encrypted-state), [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md#state-encryption-basics-opentofu-17)
- **The `removed` block** takes a resource out of state without destroying it, declaratively. → [Module 05](../05-state-management/05-state-management.md#the-removed-block)
- **Provider-defined functions** such as `provider::local::direxists()`. → [Module 03](../03-providers-and-resources/03-providers-and-resources.md#provider-defined-functions)
- **`import` blocks with `for_each`**, and dynamic keys in `to`. → [Module 12](../12-advanced-patterns/12-advanced-patterns.md#import-with-for_each-17)

**Smaller changes:** new functions `templatestring`, `base64gunzip`, `cidrcontains`, `urldecode` and `issensitive`; the `-concise` flag; `tofu state ls/move/remove` as aliases of `list/mv/rm`; `tofu init -json`; XDG base directory support for the CLI config.

**Upgrade notes:** the S3 backend's `use_legacy_workflow` now defaults to `false` and is deprecated. If you relied on the old credential lookup order, set credentials explicitly before 1.8 removes the option.

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu 1.8

**Released 2024-07-29.**

**Headline features:**

- **Early (static) evaluation.** Variables and locals can be used where only literals were allowed before: `backend` blocks, module `source` and `version`, and the `encryption` block. → [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#early-evaluation), [Module 06](../06-modules/06-modules.md#dynamic-sources-and-early-evaluation), [Module 07](../07-workspaces/07-workspaces.md#variable-driven-backend-keys-early-evaluation)
- **`.tofu` files.** A `main.tofu` file overrides `main.tf` in the same directory, but only for OpenTofu. Use it to ship OpenTofu-only syntax in a module that Terraform also reads. → [Module 01](../01-introduction/01-introduction.md#tf-vs-tofu-extensions), [Module 06](../06-modules/06-modules.md#use-tofu-files-for-opentofu-only-features)
- **Test mocks and overrides:** `mock_provider`, `mock_resource`, `mock_data`, `override_resource`, `override_data` and `override_module`. → [Module 11](../11-testing/11-testing.md#mocks-and-overrides)

**Smaller changes:** `TF_STATE_PERSIST_INTERVAL` controls how often state is saved during a long apply; state files are written as compact JSON. In 1.8.3, `TOFU_ENABLE_STATIC_SENSITIVE` let you use sensitive values in static contexts; 1.9 made that the default.

**Upgrade notes:** **breaking**, the S3 backend option `use_legacy_workflow` was removed. A configuration that still sets it fails at `tofu init`.

### Try It: Early Evaluation

[`examples/v1.8-early-evaluation`](examples/v1.8-early-evaluation/) uses variables in three places that 1.7 would reject:

```hcl
terraform {
  backend "local" {
    path = "state/${var.environment}.tfstate"
  }

  encryption {
    key_provider "pbkdf2" "main" {
      passphrase = var.state_passphrase
    }
    # method and state/plan blocks omitted, see versions.tf
  }
}

module "greeting" {
  source = "./modules/greeting-${var.module_variant}"
  # ...
}
```

```text
$ tofu init -var environment=prod
Initializing the backend...
Successfully configured the backend "local"! OpenTofu will automatically
use this backend unless the backend configuration changes.
Initializing modules...
- greeting in modules/greeting-v2

$ tofu apply -var environment=prod
...
Outputs:

greeting_file = "./output/greeting-prod.txt"
module_variant = "v2"

$ head -c 160 state/prod.tfstate
{"serial":1,"lineage":"2d7e72f5-30eb-f301-9431-996d2005a099","meta":{"key_provider.pbkdf2.main":"eyJzYWx0IjoiQ0NVQUVJNlZzZXFxUlJJczQ0SUk5T012WlEzMkkzREJobmVqeFN1QkFLQT0i
```

The state lands in `state/prod.tfstate`, and it is encrypted: the file holds `encrypted_data`, not resources. Early evaluation still happens at **init time**. Changing the module source without re-running `init` is an error:

```text
$ tofu plan -var environment=prod -var module_variant=v1

Error: Module source has changed

  on main.tf line 8, in module "greeting":
   8:   source = "./modules/greeting-${var.module_variant}"

The source address was changed from "./modules/greeting-v2" to
"./modules/greeting-v1" since this module was installed. Run "tofu init" to
install all modules required by this configuration.
```

The example marks `module_variant` as `const = true` (1.12+, see [below](#try-it-const-and-the-language-block)), which documents that it is meant for static evaluation.

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu 1.9

**Released 2025-01-09.**

**Headline features:**

- **Provider `for_each`.** One provider block creates several configurations, for example one per region. → [Module 03](../03-providers-and-resources/03-providers-and-resources.md#provider-for_each-19), [Module 06](../06-modules/06-modules.md#provider-for_each-opentofu-19), [Module 12](../12-advanced-patterns/12-advanced-patterns.md#provider-for_each)
- **`-exclude`**, the opposite of `-target`: plan everything *except* the given addresses and what depends on them. → [Module 05](../05-state-management/05-state-management.md#targeting-and-excluding-resources)

**Smaller changes:** `encrypted_metadata_alias` for key providers; OpenTofu prompts for variables that early evaluation needs; `-consolidate-warnings` and `-consolidate-errors`; `-show-sensitive`; multi-line input in `tofu console`; `override_resource` and friends inside `mock_provider`; changes to the encryption configuration migrate automatically; **variable validation can refer to other variables** ([Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#cross-variable-validation-19)).

**Upgrade notes:**

- Sensitive values are no longer allowed in a `backend` block or a module `source`. Before, they could leak into `.terraform/`.
- Using the official image `ghcr.io/opentofu/opentofu` as a **base image** was deprecated, with removal planned for 1.10. See [Upgrade Gotchas](#upgrade-gotchas).

### Try It: Provider for_each

[`examples/v1.9-provider-for-each`](examples/v1.9-provider-for-each/):

```hcl
provider "local" {
  alias    = "by_env"
  for_each = var.environments # ["dev", "prod"]
}

resource "local_file" "marker" {
  for_each = var.environments
  provider = local.by_env[each.key]
  # ...
}
```

`tofu plan` shows one `local_file.marker["dev"]` and one `local_file.marker["prod"]`, each created through its own provider instance. Keep the provider's `for_each` keys in step with the resources' keys: removing a key from the provider while resources still use it is an error (see Module 03).

### Try It: -exclude

[`examples/v1.9-exclude`](examples/v1.9-exclude/) chains three `terraform_data` resources: `network` ← `database` ← `app`. Excluding `database` also excludes `app`, because `app` depends on it:

```text
$ tofu plan -exclude=terraform_data.database
...
  # terraform_data.network will be created
...
Plan: 1 to add, 0 to change, 0 to destroy.

Warning: Resource targeting is in effect

You are creating a plan with either the -target option or the -exclude
option, which means that the result of this plan may not represent all of the
changes requested by the current configuration.
```

1.10 added `-exclude-file` and `-target-file`, which read one address per line (with `#` comments). `tofu plan -exclude-file=excludes.txt` and `tofu plan -target-file=targets.txt` give the same one-resource plan in this example.

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu 1.10

**Released 2025-06-24.** A large release.

**Headline features:**

- **OCI registries.** Modules from `oci://` sources and providers from an `oci_mirror`, so you can host both in a container registry you already run. → [Module 06](../06-modules/06-modules.md#oci-registries-opentofu-110)
- **`deprecated`** on module variables and outputs. → [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#deprecated-110), [Module 06](../06-modules/06-modules.md#deprecating-inputs-and-outputs)
- **S3 native locking** with `use_lockfile = true`: a lock object next to the state, no DynamoDB table needed. → [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md#locking-with-use_lockfile)
- **Short-circuit `&&` and `||`.** The right-hand side is not evaluated when the left already decides the result. → [Module 08](../08-functions-and-expressions/08-functions-and-expressions.md#short-circuit-evaluation-opentofu-110)
- **`moved` between resource types** (when the provider supports it), and `removed` with `lifecycle` and destroy-time provisioners. → [Module 12](../12-advanced-patterns/12-advanced-patterns.md#moving-between-resource-types-110), [Module 12](../12-advanced-patterns/12-advanced-patterns.md#removed-with-lifecycle-and-destroy-time-provisioners-110)

**Smaller changes:** the `pg` backend can store states in several tables; the provider plugin cache is safe for concurrent use ([Module 10](../10-cicd-integration/10-cicd-integration.md#provider-plugin-cache)); `element()` takes negative indexes; `-target-file` and `-exclude-file`; `-concise` now also works for `plan` and `apply`; an external-program key provider and `chain` for `pbkdf2`; `tofu force-unlock` works with the `http` backend; module `version = null` means "no constraint"; the built-in functions `provider::terraform::encode_tfvars`, `decode_tfvars` and `encode_expr`; `tofu show -state` and `-plan=FILE`; plan summaries count "forgotten" resources; experimental OpenTelemetry tracing.

**Upgrade notes:**

- Minimum platforms: Linux kernel 3.2, macOS 11 Big Sur.
- The official image may no longer be used as a base image.
- **`pg` backend:** do not run 1.10 and older versions against the same database. Locking changed, and mixing versions risks data loss. Upgrade every user and pipeline at once.
- On Windows, directory junctions are no longer treated as symlinks.
- Lock files: entries for providers that OpenTofu rebuilt are remapped from `registry.terraform.io` to `registry.opentofu.org`, and `zh:` hashes are recorded. Expect a lock-file diff on the first `init -upgrade`.

### Try It: deprecated

[`examples/v1.10-deprecated`](examples/v1.10-deprecated/): the child module deprecates the input `log_format` and the output `url`, and the root module uses both.

```text
$ tofu plan
...
Warning: Variable marked as deprecated by the module author

  on main.tf line 10, in module "app":
  10:   log_format = "json" # deprecated input: triggers a warning

Variable "log_format" is marked as deprecated with the following message:
log_format is ignored since v2 of this module; remove it.

Warning: Value derived from a deprecated source

  on main.tf line 14, in output "app_url":
  14:   value = module.app.url # deprecated output: triggers a warning

This value is derived from module.app.url, which is deprecated with the
following message:

Use the endpoint output instead; url will be removed in v3.
```

Using the replacement output `module.app.endpoint` produces no warning. [Exercise 2](#exercise-2--medium-deprecate-a-module-input) builds the full migration path for an input.

### Try It: Short-Circuit Evaluation

[`examples/v1.10-short-circuit`](examples/v1.10-short-circuit/):

```hcl
locals {
  tls_enabled = var.tls != null && var.tls.enabled
  latest      = element(var.releases, -1) # negative index: 1.10+
}
```

With `tls = null`, 1.13 never evaluates `var.tls.enabled`:

```text
$ tofu apply
...
latest_release = "1.13"
port = 80
tls_enabled = false

$ tofu apply -var 'tls={enabled=true,port=8443}'
...
port = 8443
tls_enabled = true
```

OpenTofu 1.9.4 evaluates both sides and fails on the same pattern:

```text
$ echo 'null != null && null.enabled' | tofu console    # OpenTofu 1.9.4
Error: Attempt to get attribute from null value
...
This value is null, so it does not have any attributes.
```

If your modules must still work on 1.9 or older, keep the old `var.tls == null ? false : var.tls.enabled` form.

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu 1.11

**Released 2025-12-09.**

**Headline features:**

- **Ephemeral values:** ephemeral input variables and outputs, ephemeral resources, and write-only attributes. A value marked ephemeral is never written to state or to a plan file. → [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-values-and-write-only-attributes), [Module 12](../12-advanced-patterns/12-advanced-patterns.md#ephemeral-values-and-write-only-attributes)
- **`enabled`** inside `lifecycle`: a clearer replacement for `count = cond ? 1 : 0`, without the `[0]` index. → [Module 03](../03-providers-and-resources/03-providers-and-resources.md#enabled-111), [Module 12](../12-advanced-patterns/12-advanced-patterns.md#enabled-111)

**Smaller changes:** the `azure_vault` key provider; `for_each` on `mock_provider`; `tofu show -config` and `-module`; `-var` and `-var-file` are accepted by `tofu apply <planfile>` (it errors if a non-ephemeral value differs from the plan); a warning when a variable value has object attributes the type does not declare.

**Upgrade notes:**

- macOS 12 Monterey or later is required.
- `azurerm` backend: `endpoint` and `msi_endpoint` are gone, and `environment` and `metadata_host` are now mutually exclusive. Change the backend block, then run `tofu init -reconfigure`, **not** `-migrate-state`.
- `issensitive()` returns an unknown value when its argument is unknown.
- Test mocks follow the provider schema strictly. Mock values for attributes the schema does not have are now errors.
- Module sources on S3 use the standard AWS SDK credential chain.
- TLS no longer accepts SHA-1 signatures. SSH certificates follow draft-miller-ssh-cert-03.
- **In a patch release (1.11.4):** modules with their own `provider` blocks reject `enabled`.

### Try It: Ephemeral Variables

[`examples/v1.11-ephemeral`](examples/v1.11-ephemeral/) passes an ephemeral variable to a `local-exec` provisioner through an environment variable:

```hcl
variable "api_token" {
  type      = string
  ephemeral = true
  default   = "demo-token-not-real"
}
```

```text
$ TF_VAR_api_token=from-env-123 tofu apply
...
terraform_data.deploy (local-exec): token has 12 characters
terraform_data.deploy: Creation complete after 0s [id=b52ac57f-b3c7-93ba-d6f9-6c5d35b43091]

Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

$ grep -c from-env-123 terraform.tfstate
0
```

An ephemeral value cannot flow into a normal output. Adding `output "token" { value = var.api_token }` fails:

```text
Error: Output does not allow ephemeral value

The value that was generated for the output is ephemeral, but it is not
configured to allow one.
```

Ephemeral outputs are only allowed in child modules (`ephemeral = true` on the output); Module 04 covers the rules.

### Try It: enabled

[`examples/v1.11-enabled`](examples/v1.11-enabled/):

```hcl
resource "local_file" "notes" {
  # ...
  lifecycle {
    enabled = var.write_notes
  }
}

output "notes_file" {
  value = var.write_notes ? local_file.notes.filename : null
}
```

`tofu plan -var write_notes=false` plans `1 to destroy` and the output changes to `null`. The conditional in the output is required: a disabled resource *is* `null`, so a bare `local_file.notes.filename` fails with `Attempt to get attribute from null value`. To switch an existing `count` resource over without recreating it, add a `moved` block from `[0]` ([Exercise 1](#exercise-1--easy-replace-count-with-enabled)).

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu 1.12

**Released 2026-05-14.**

**Headline features:**

- **Dynamic `prevent_destroy`:** it can refer to variables and other values in the module. → [Module 03](../03-providers-and-resources/03-providers-and-resources.md#prevent_destroy), [Module 07](../07-workspaces/07-workspaces.md#protecting-an-environment-dynamic-prevent_destroy), [Module 12](../12-advanced-patterns/12-advanced-patterns.md#dynamic-prevent_destroy-112)
- **`lifecycle { destroy = false }`:** destroying or removing the resource only forgets it from state. → [Module 03](../03-providers-and-resources/03-providers-and-resources.md#destroy--false-112), [Module 12](../12-advanced-patterns/12-advanced-patterns.md#destroy--false-112)
- **`const = true` variables** for values that early evaluation uses. → [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#const-112)
- **The `language` block** for OpenTofu version constraints. → [Module 02](../02-installation/02-installation.md#declaring-the-opentofu-version)
- **`-json-into=FILE`:** the human-readable output on the terminal and the JSON stream in a file, from one run.
- **Lock files with every platform's checksums.** `tofu init` records `h1:` and `zh:` hashes for all platforms from the registry, so `tofu providers lock` is rarely needed. → [Module 02](../02-installation/02-installation.md#lock-files-across-platforms)

**Smaller changes:** `-deprecation=` controls warnings about deprecated provider-schema attributes; `import` blocks accept an `identity` object instead of `id` ([Module 12](../12-advanced-patterns/12-advanced-patterns.md#identity-instead-of-id-112)); `replace_triggered_by` also fires when the referenced resource is *replaced*; `yamldecode` handles the `<<` merge tag; `tofu destroy -suppress-forget-errors`; `tofu console -lock`; concurrent provider downloads; a `network_mirror` option to trust all hashes the mirror reports; the local backend writes pretty-printed JSON; the S3 backend picks up credentials from `aws login`.

**Upgrade notes:**

- The WinRM connection type for provisioners is **deprecated**: it still works in 1.12, with a warning each time it is used. In 1.13 it stops working (see below).
- The `OPENTOFU_USER_AGENT` environment variable is **removed**.
- On Unix, `tofu login` honours the `BROWSER` environment variable.
- Lock files gain additional `h1:` hashes on the next `init` that updates them.
- 1.12 is the last series for macOS 12, and 32-bit builds will be phased out.
- **Not in the changelog:** 1.12.14 (and 1.13.12) ignore `terraform { required_version }` in `.tf` files; only `.tofu` files and the `language` block are enforced. See [Upgrade Gotchas](#upgrade-gotchas).

### Try It: destroy = false

[`examples/v1.12-destroy-false`](examples/v1.12-destroy-false/) has a `local_file.audit_log` with `destroy = false` and a `terraform_data.database` with `prevent_destroy = var.protect_database`.

```text
$ tofu destroy
...
Plan: 0 to add, 0 to change, 1 to destroy, 1 to forget.
terraform_data.database: Destroying... [id=b17afbcf-1151-7522-4a18-b0f116979ee7]
terraform_data.database: Destruction complete after 0s

Error: Destroy was successful but left behind forgotten instances

As requested, OpenTofu has not deleted some remote objects that are no longer
managed by this configuration. Those objects continue to exist in their
remote system and so may continue to incur charges. Refer to the original
plan for more information.

To suppress this error for the future 'destroy' runs, you can add the CLI
flag "-suppress-forget-errors".

$ echo $?
1
$ ls output/
audit.log
```

The exit status is 1 even though everything went as configured, so a CI job running `tofu destroy` fails. Add `-suppress-forget-errors` (1.12+) when forgetting is expected. With `-var protect_database=true`, the same destroy stops before changing anything:

```text
Error: Resource instance cannot be destroyed

  on main.tf line 23:
  23: resource "terraform_data" "database" {

Resource instance terraform_data.database has prevent_destroy set, but the
plan calls for it to be destroyed.
To proceed, either disable prevent_destroy for this resource or exclude
instances of this resource from this round using:
    -exclude="terraform_data.database"
```

### Try It: const and the language Block

[`examples/v1.12-const`](examples/v1.12-const/) chooses a module source with a `const` variable. Set `const = false` and `tofu init` refuses:

```text
Error: Unable to use variable in static context

  on main.tf line 14, in module "files":
  14:   source = "./modules/files-${var.files_version}"

The variable "files_version" cannot be used in a static context, because it
is declared as "const = false".
```

[`examples/v1.12-language-block`](examples/v1.12-language-block/) declares the OpenTofu version it needs:

```hcl
language {
  compatible_with {
    opentofu = ">= 1.13.0, < 2.0.0"
  }
}
```

Change the constraint to `">= 1.14.0"` and `tofu init` on 1.13.12 fails:

```text
Error: Incompatible module

  on versions.tf line 6, in language:
   6:     opentofu = ">= 1.14.0"

This module is not compatible with OpenTofu v1.13.12.
To proceed, either choose another supported OpenTofu version or update this
version constraint. Version constraints are normally set for good reason, so
updating the constraint may lead to other errors or unexpected behavior.
```

OpenTofu older than 1.12 does not know the `language` block. 1.9.4 fails with `Error: Unsupported block type … Blocks of type "language" are not expected here.` instead ([Module 14](../14-troubleshooting/14-troubleshooting.md#unsupported-block-type-after-an-upgrade-or-downgrade)). The 1.12 changelog therefore says module authors *"should delay adopting this new syntax until they are ready to require OpenTofu v1.12.0 or later"*. The backward-compatible interim solution is a `terraform { required_version = ... }` block in a **`.tofu`** file, which only OpenTofu reads and which it does enforce ([Module 02](../02-installation/02-installation.md#declaring-the-opentofu-version)).

### Try It: -json-into

[`examples/v1.12-json-into`](examples/v1.12-json-into/):

```text
$ tofu plan -json-into=plan-log.jsonl
...
Plan: 1 to add, 0 to change, 0 to destroy.

$ jq -r .type plan-log.jsonl | sort | uniq -c
      1 change_summary
      1 outputs
      1 planned_change
      1 version

$ jq -c 'select(.type=="change_summary") | .changes' plan-log.jsonl
{"add":1,"change":0,"import":0,"remove":0,"forget":0,"operation":"plan"}
```

Before 1.12 you had to choose between `-json` (for tools) and normal output (for people), or run the command twice. `-json-into` works for `init`, `validate`, `plan` and `apply`.

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu 1.13

**Released 2026-09-30.** The current series.

**Headline features:**

- **`convert(value, type)`** converts a value to any type constraint, nested object types included. → [Module 08](../08-functions-and-expressions/08-functions-and-expressions.md#type-conversion-functions)
- **`assume*` functions:** `assumeequal`, `assumelistlength` (plus `…min`/`…max`), `assumemaplength`, `assumesetlength`, `assumenotnull` and `assumestringprefix`. They tell the planner something about a value that is still unknown; the promise is checked during apply. → [Module 08](../08-functions-and-expressions/08-functions-and-expressions.md#assume-functions-opentofu-113)
- **`errored.tfstate` on a crash.** If OpenTofu panics during apply, it writes the partial state it has, for recovery. → [Module 14](../14-troubleshooting/14-troubleshooting.md#crash-during-apply)
- **Windows on ARM64** is an official platform.

**Experiments** (not for production): *symbol libraries* (reusable functions and types, enabled in the `language` block's experiments list) and *linting* with `-lint`.

**Smaller changes:** additional authenticated data for KMS key providers (`additional_authenticated_data` for `gcp_kms`, `encryption_context` for `aws_kms`, `associated_data` for `openbao`); `tofu providers lock -oci-mirror`; test overrides that match instances and wildcards; plan files embed provider schemas; a shorter "No changes" message; Unicode 17; `cidrsubnets` with more than 32 new bits for IPv6; `TRACEPARENT` passed to `local-exec`.

**Upgrade notes:**

- **WinRM provisioner connections no longer work.** The changelog calls the connection type removed, but on 1.13.12 `validate` and `plan` still only print the deprecation warning ("will be removed in a future version"); the provisioner fails at **apply** with "Provisioners no longer support WinRM". Migrate Windows provisioning to SSH (modern Windows ships OpenSSH). Details in [Upgrade Gotchas](#upgrade-gotchas).
- **`base64gzip()` output changed.** The result still decompresses to the same bytes, but the bytes themselves differ, so resources using it may plan an update or a replacement.
- macOS 13 Ventura or later is required.
- **Last series with 32-bit builds** (`*_386`, `*_arm`). `tofu init` warns on 32-bit platforms; 1.14 will not ship them.
- The SSH client parsers are stricter and may reject input that used to be accepted.
- Patch notes: 1.13.8 restored `-v` as an alias for `version`; 1.13.11 changed how `bastion_host_key` is used (see [Reading a Changelog](#reading-a-changelog)).

### Try It: convert and assume Functions

[`examples/v1.13-convert-assume`](examples/v1.13-convert-assume/):

```hcl
locals {
  ports = convert(var.raw_ports, set(number)) # ["80", "443", "443"]
  services = convert(
    [{ name = "web", port = "80" }, { name = "api", port = "8443" }],
    list(object({ name = string, port = number }))
  )
}

resource "terraform_data" "zones" {
  input = ["zone-a", "zone-b"]
}

resource "terraform_data" "per_zone" {
  count = length(assumelistlength(tolist(terraform_data.zones.output), 2, 2))
  input = "subnet-${count.index}"
}
```

`terraform_data.zones.output` is unknown until apply, so `count = length(tolist(terraform_data.zones.output))` cannot be planned:

```text
Error: Invalid count argument

  on main.tf line 27, in resource "terraform_data" "per_zone":
  27:   count = length(tolist(terraform_data.zones.output))

The "count" value depends on resource attributes that cannot be determined
until apply, so OpenTofu cannot predict how many instances will be created.
```

With `assumelistlength(..., 2, 2)`, the plan shows `terraform_data.per_zone[0]` and `[1]`, and the apply output includes:

```text
ports = toset([
  80,
  443,
])
services = tolist([
  {
    "name" = "web"
    "port" = 80
  },
  {
    "name" = "api"
    "port" = 8443
  },
])
```

If the assumption turns out to be wrong, the apply stops at that point. A list of three zones gives:

```text
Error: Invalid function argument

  on main.tf line 27, in resource "terraform_data" "per_zone":
  27:   count = length(assumelistlength(tolist(terraform_data.zones.output), 2, 2))
    ├────────────────
    │ while calling assumelistlength(value, min_length, max_length)
    │ terraform_data.zones.output is tuple with 3 elements

Invalid value for "value" parameter: assumption was not upheld.
```

Note that `terraform_data.zones` was already created when the error was raised. An assumption is a promise checked during apply, not a guard that runs before it.

[↑ Back to TOC](#table-of-contents)

---

## Feature Detection Matrix

Use this table to find the lowest OpenTofu version a configuration needs. Take the highest "Min version" among the features you use, and put it in your `language` block (or in a `.tofu` file's `required_version` if you must support versions before 1.12).

| Feature | Min version | Taught in |
|---|---|---|
| `tofu test`, OpenTofu registry | 1.6 | [Module 11](../11-testing/11-testing.md) |
| State and plan encryption (`encryption` block) | 1.7 | [Module 05](../05-state-management/05-state-management.md#encrypted-state), [09](../09-backends-and-remote-state/09-backends-and-remote-state.md#state-encryption-basics-opentofu-17) |
| `removed` block | 1.7 | [Module 05](../05-state-management/05-state-management.md#the-removed-block) |
| Provider-defined functions `provider::<name>::<fn>` | 1.7 | [Module 03](../03-providers-and-resources/03-providers-and-resources.md#provider-defined-functions) |
| `import` with `for_each` | 1.7 | [Module 12](../12-advanced-patterns/12-advanced-patterns.md#import-with-for_each-17) |
| `templatestring`, `base64gunzip`, `cidrcontains`, `urldecode`, `issensitive` | 1.7 | [Module 08](../08-functions-and-expressions/08-functions-and-expressions.md) |
| Variables in `backend`, module `source`/`version`, `encryption` | 1.8 | [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#early-evaluation) |
| `.tofu` files | 1.8 | [Module 01](../01-introduction/01-introduction.md#tf-vs-tofu-extensions) |
| `mock_provider`, `override_*` in tests | 1.8 | [Module 11](../11-testing/11-testing.md#override_resource-override_data-override_module) |
| Provider `for_each` | 1.9 | [Module 03](../03-providers-and-resources/03-providers-and-resources.md#provider-for_each-19) |
| `-exclude` | 1.9 | [Module 05](../05-state-management/05-state-management.md#targeting-and-excluding-resources) |
| Cross-variable validation | 1.9 | [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#cross-variable-validation-19) |
| OCI module sources and provider mirrors | 1.10 | [Module 06](../06-modules/06-modules.md#oci-registries-opentofu-110) |
| `deprecated` on variables and outputs | 1.10 | [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#deprecated-110) |
| S3 `use_lockfile` | 1.10 | [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md#locking-with-use_lockfile) |
| Short-circuit `&&` / `\|\|`, negative `element()` index | 1.10 | [Module 08](../08-functions-and-expressions/08-functions-and-expressions.md#short-circuit-evaluation-opentofu-110) |
| `moved` across resource types | 1.10 | [Module 12](../12-advanced-patterns/12-advanced-patterns.md#moving-between-resource-types-110) |
| `-target-file`, `-exclude-file` | 1.10 | [Module 05](../05-state-management/05-state-management.md#targeting-and-excluding-resources) |
| Ephemeral variables, outputs, resources; write-only attributes | 1.11 | [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-values-and-write-only-attributes) |
| `lifecycle { enabled }` | 1.11 | [Module 03](../03-providers-and-resources/03-providers-and-resources.md#enabled-111) |
| Dynamic `prevent_destroy` | 1.12 | [Module 07](../07-workspaces/07-workspaces.md#protecting-an-environment-dynamic-prevent_destroy) |
| `lifecycle { destroy = false }` | 1.12 | [Module 03](../03-providers-and-resources/03-providers-and-resources.md#destroy--false-112) |
| `const` variables | 1.12 | [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#const-112) |
| `language { compatible_with }` | 1.12 | [Module 02](../02-installation/02-installation.md#declaring-the-opentofu-version) |
| `import` with `identity` | 1.12 | [Module 12](../12-advanced-patterns/12-advanced-patterns.md#identity-instead-of-id-112) |
| `-json-into`, `-suppress-forget-errors` | 1.12 | this module |
| `convert()`, `assume*()` | 1.13 | [Module 08](../08-functions-and-expressions/08-functions-and-expressions.md#assume-functions-opentofu-113) |
| `errored.tfstate` after a crash | 1.13 | [Module 14](../14-troubleshooting/14-troubleshooting.md#crash-during-apply) |

A feature from a newer release usually fails on an older OpenTofu with a parse error such as `Unsupported block type` or `Unsupported argument`, or `Call to unknown function` for a new function. If you see one of these right after someone downgraded or used an old CI image, check this table first.

[↑ Back to TOC](#table-of-contents)

---

## Upgrade Runbook

### The Runbook at a Glance

```mermaid
flowchart TD
    A["Read UPGRADE NOTES of every version<br/>between current and target"] --> B{"Any note that<br/>affects you?"}
    B -- yes --> C["Fix config / platform first<br/>(WinRM, base64gzip, macOS, 32-bit, backend options)"]
    B -- no --> D
    C --> D["Bump the version in one place each:<br/>language block, CI TOFU_VERSION,<br/>.opentofu-version, container tag"]
    D --> E["Back up state with tofu state pull<br/>for every workspace"]
    E --> F["tofu init -upgrade<br/>review the lock file diff"]
    F --> G["tofu plan -detailed-exitcode"]
    G --> H{"Exit code 0<br/>(no changes)?"}
    H -- "2 (changes)" --> I["Explain every change:<br/>expected from the notes?"]
    I -- no --> R["Stop and roll back"]
    I -- "yes, accepted" --> J
    H -- yes --> J["Canary: apply in one<br/>non-production workspace"]
    J --> K{"Healthy?"}
    K -- no --> R
    K -- yes --> L["Roll out workspace by workspace,<br/>production last"]
    R --> M["Restore old binary and lock file;<br/>push state backup only if state was rewritten"]
```

### Step by Step

1. **Read the notes.** Read the UPGRADE NOTES, BREAKING CHANGES and SECURITY ADVISORIES of every version from your current one to the target, patch releases included (see [Reading a Changelog](#reading-a-changelog)). The [gotchas](#upgrade-gotchas) below list the ones that hit people most.

2. **Pin, then bump, in one change.** Your OpenTofu version lives in several places. Change all of them in one commit, so nothing runs a mix of versions:
   - the `language { compatible_with { opentofu = "..." } }` block (1.12+) or the `required_version` in a `.tofu` file ([Module 02](../02-installation/02-installation.md#declaring-the-opentofu-version));
   - the CI variable, for example `TOFU_VERSION`, and any pinned container image tag ([Module 10](../10-cicd-integration/10-cicd-integration.md));
   - `.opentofu-version` or the version-manager config used on laptops ([Module 02](../02-installation/02-installation.md#upgrade-strategy)).

   Raising the *lower* bound of the constraint is what stops an old binary from writing state in the new format by accident.

3. **Back up the state.** For every workspace, before the first command of the new version touches it:

   ```bash
   for ws in $(tofu workspace list | tr -d ' *'); do
     tofu workspace select "$ws"
     tofu state pull > "backup-${ws}-$(date -u +%Y-%m-%d).tfstate"
   done
   ```

   A newer OpenTofu writes state that an older one may refuse to read, so treat the upgrade as **one-way** once the new version has written state. If the state is encrypted, `state pull` writes it **decrypted**. Keep the backup somewhere as safe as the state itself, and out of Git. ([Module 05](../05-state-management/05-state-management.md#tofu-state-pull--tofu-state-push))

4. **Upgrade dependencies and review the lock file.** `tofu init -upgrade`, then `git diff .terraform.lock.hcl`. Since 1.12, `init` records `h1:` and `zh:` hashes for every platform from the registry. On a fresh init of `hashicorp/local` 2.9.1 the lock file had 15 `h1:` and 15 `zh:` entries. A large one-off diff on the first 1.12+ init is therefore normal. A **provider version** change in that diff is not routine: review it like any other dependency bump ([Module 13](../13-healthcheck/13-healthcheck.md#upgrade-providers-safely)). Upgrade OpenTofu and providers in separate changes if you can, so you know which one changed the plan.

5. **Require a no-op plan.** `tofu plan -detailed-exitcode` returns 0 for no changes, 2 for changes and 1 for errors. After a pure OpenTofu upgrade the answer should be 0. Expected exceptions are listed in the notes, for example the one-off `base64gzip()` diff in 1.13. Anything else, stop and find out why.

6. **Canary, then roll out.** Apply in one non-production workspace (or one stack) first and let it run through a normal day. Then upgrade the others one at a time, production last. The `pg` backend in 1.10 is the exception: all users of one database must change at once.

### Rolling Back

- **Nothing applied yet:** revert the commit from step 2. The old binary and the old lock file come back with it.
- **The new version applied:** the state may now be in a newer format. Prefer rolling *forward* (fix the configuration, take a newer patch). If you must go back, restore the old binary and lock file, then `tofu state push` the backup from step 3. This discards whatever the new version recorded, so compare it with the current state first. `state push` refuses a backup with an older serial or a different lineage unless you add `-force`; only use `-force` when you are sure the backup is what you want.
- **A crash during apply (1.13+):** OpenTofu writes `errored.tfstate` with the partial state. Review it, then `tofu state push errored.tfstate` ([Module 14](../14-troubleshooting/14-troubleshooting.md#crash-during-apply)).

[Exercise 3](#exercise-3--hard-an-upgrade-pre-flight-script) turns steps 3–5 into a script.

[↑ Back to TOC](#table-of-contents)

---

## Upgrade Gotchas

| Gotcha | Since | What happens | What to do |
|---|---|---|---|
| `required_version` in a `.tf` file | seen on 1.12.14, 1.13.12 | Ignored by OpenTofu: `terraform { required_version = "< 1.0.0" }` in a `.tf` file does not stop 1.12.14 or 1.13.12 from running `init`. The same block in a `.tofu` file is enforced. This is not in the changelog; it was checked with both versions. | Use the `language` block (1.12+), or `required_version` in a `.tofu` file for older versions. |
| `base64gzip()` output | 1.13 | Different bytes, same decompressed content. A resource argument built with it may plan an update or replacement. | Expect a one-off diff; check that only those arguments change. |
| WinRM provisioners | deprecated 1.12 (warning, still works); fails at apply from 1.13 | See below: on 1.13 `validate` and `plan` pass, and the error only appears during **apply**. | Move to SSH before upgrading. |
| 32-bit platforms (`*_386`, `*_arm`) | 1.13 is the last | `init` warns on 32-bit; 1.14 will not ship these builds. | Move runners to `amd64`/`arm64`. |
| macOS minimum | 1.10, 1.11, 1.13 | 1.10 needs macOS 11, 1.11 and 1.12 need macOS 12, 1.13 needs macOS 13. | Check laptops and macOS CI runners. |
| Official image as a base image | deprecated 1.9, unsupported from 1.10 | `FROM ghcr.io/opentofu/opentofu` for your own tool image is no longer supported. | Copy the binary from the `-minimal` image into your own base ([Module 02](../02-installation/02-installation.md#container-image)). |
| `OPENTOFU_USER_AGENT` | removed 1.12 | No longer overrides the User-Agent header. | Remove it; adjust proxies that filtered on it. |
| `BROWSER` | 1.12 | On Unix, `tofu login` opens the browser named in `BROWSER`. | Unset it in environments where that is wrong. |
| S3 locking: DynamoDB vs `use_lockfile` | 1.10 | `use_lockfile` (1.10+) needs no DynamoDB table. The S3 backend docs say the team has **no plans to deprecate** `dynamodb_table`; `use_lockfile` is the preferred option. | To switch, enable both (OpenTofu takes both locks), roll that out to every user, then remove `dynamodb_table` and run `tofu init -reconfigure` ([Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md#moving-off-dynamodb-locking)). Switching directly risks two runs not seeing each other's lock. Terraform 1.11+ *does* deprecate DynamoDB locking, which matters for modules shared with Terraform users. |
| S3 `use_legacy_workflow` | removed 1.8 | `init` fails if it is still set. | Delete it; set credentials explicitly. |
| `azurerm` backend options | 1.11 | `endpoint`/`msi_endpoint` removed; `environment` and `metadata_host` mutually exclusive. | Change the block, then `tofu init -reconfigure`. |
| `pg` backend with mixed versions | 1.10 | Locking changed; mixing versions risks data loss. | Upgrade every user of the database at once. |
| `ssh` with a bastion | 1.13.11, 1.12.13 | `bastion_host_key` is now used for the bastion; before, `host_key` was used. | Set `bastion_host_key` explicitly. |
| `enabled` in modules with provider blocks | 1.11.4 | Rejected, as `count`/`for_each` already were. | Move provider blocks to the root module. |
| `errored.tfstate` | 1.13 | Appears after a crash or a failed state save; it is the partial state, not junk. | Review it and `state push` it; keep it out of Git. |
| Lock file churn | 1.10, 1.12 | Remapped provider addresses (1.10) and all-platform `h1:` hashes (1.12) produce large diffs. | Review once; commit the result. |

On 1.13.12, a WinRM `connection` still passes `tofu validate` and `tofu plan` with only a deprecation warning. The warning text still says it "will be removed in a future version":

```text
Warning: WinRM connection type is deprecated

The winrm connection type is deprecated and will be removed in a future
version of OpenTofu.
```

The failure comes at apply, after other resources may already have changed:

```text
Error: remote-exec provisioner error
...
'winrm' connections are not supported in OpenTofu v1.13 or later

Error: Provisioners no longer support WinRM

The "winrm" connection type is no longer supported in OpenTofu v1.13 and
later, because some of the upstream client libraries it had relied on are no
longer maintained.
```

So a green plan in CI does **not** prove a WinRM configuration still works. Search for it before upgrading: `grep -rn 'type *= *"winrm"' .`. [Module 03](../03-providers-and-resources/03-providers-and-resources.md#connection-blocks-and-remote-provisioners) shows the SSH equivalent.

The `base64gzip()` change is easy to see in the console. The input is the same, but the bytes differ:

```text
$ echo 'base64gzip("hello opentofu")' | tofu console    # OpenTofu 1.12.14
"H4sIAAAAAAAA/8pIzcnJV8gvSM0ryU8rBQAAAP//AQAA//8Avu6HDgAAAA=="

$ echo 'base64gzip("hello opentofu")' | tofu console    # OpenTofu 1.13.12
"H4sIAAAAAAAA/wAOAPH/aGVsbG8gb3BlbnRvZnUAAAD//wMAAL7uhw4AAAA="
```

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/).

### Exercise 1 — Easy: Replace count with enabled

Start with this configuration and apply it:

```hcl
variable "write_report" {
  type    = bool
  default = true
}

resource "local_file" "report" {
  count           = var.write_report ? 1 : 0
  filename        = "${path.module}/output/report.txt"
  content         = "weekly report\n"
  file_permission = "0644"
}
```

Then:

1. Replace `count` with `lifecycle { enabled = var.write_report }`
2. Add whatever is needed so that `tofu plan` reports `Plan: 0 to add, 0 to change, 0 to destroy.` (no replacement)
3. Add an output `report_file` that works both when the resource is enabled and when it is disabled
4. Declare the minimum OpenTofu version this configuration now needs

### Exercise 2 — Medium: Deprecate a Module Input

A module has an input `name_prefix` that you want to rename to `prefix` without breaking existing callers.

1. Write a module (`modules/bucket-name`) with both inputs. Mark `name_prefix` as deprecated with a helpful message
2. Make the module use `prefix` when set, fall back to `name_prefix`, and default to `"app"` when neither is set
3. Call it twice from a root module, once with each name, and show that both calls produce the same name
4. Show that only the call that uses `name_prefix` produces a warning
5. Which OpenTofu version does a caller need for this module? What happens on an older version?

### Exercise 3 — Hard: An Upgrade Pre-Flight Script

Write `upgrade-check.sh <config-dir> [backup-dir]` that automates steps 3–5 of the [runbook](#step-by-step):

1. Prints `tofu version`
2. Saves `tofu state pull` to a timestamped file (`yyyy-MM-dd_HHmmss`, UTC), and does not create an empty file when there is no state
3. Saves a copy of `.terraform.lock.hcl`, runs `tofu init -upgrade` and prints the lock-file diff
4. Runs `tofu plan -detailed-exitcode` and exits non-zero unless the plan is a no-op
5. Uses `set -euo pipefail`, supports `-h`/`--help` and passes `shellcheck`

Test it on one of this module's examples: it must fail before the first apply and pass after it.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. Where do you find out until when OpenTofu 1.12 gets security fixes?
   <details><summary>Answer</summary>In the first line of the 1.12 series' <code>CHANGELOG.md</code>: "The v1.12.x release series is supported until February 1 2027". <code>RELEASE.md</code> says there is no fixed release cycle and that each series' support period is documented in its changelog.</details>

2. Your colleague's module has `terraform { required_version = "~> 1.12.0" }` in `versions.tf`. Someone runs it with OpenTofu 1.13.12. What happens, and how should the constraint be written?
   <details><summary>Answer</summary><code>tofu init</code> succeeds: OpenTofu 1.12+ ignores <code>required_version</code> in <code>.tf</code> files, so the constraint protects nothing. Use <code>language { compatible_with { opentofu = "~&gt; 1.12.0" } }</code>. Versions before 1.12 don't know the <code>language</code> block and fail with "Unsupported block type"; if you must support them, put <code>required_version</code> in a <code>.tofu</code> file, which OpenTofu enforces.</details>

3. After upgrading from 1.12 to 1.13, the plan wants to update a resource whose `user_data` uses `base64gzip()`. Is that a bug?
   <details><summary>Answer</summary>No. 1.13 compresses differently: the output decompresses to the same content but is not byte-identical, so the argument changes once. Check that nothing else changes, then apply.</details>

4. A configuration with a WinRM `connection` passes `tofu plan` on 1.13. Is it safe to upgrade?
   <details><summary>Answer</summary>No. On 1.13 WinRM only produces a deprecation warning during validate and plan; the provisioner fails during apply with "Provisioners no longer support WinRM". Migrate to SSH first.</details>

5. Which is the minimum OpenTofu version for a configuration that uses provider `for_each`, `lifecycle { enabled }` and the `deprecated` argument?
   <details><summary>Answer</summary>1.11. Provider <code>for_each</code> is 1.9, <code>deprecated</code> is 1.10 and <code>enabled</code> is 1.11; the highest one wins.</details>

6. Why must a CI job running `tofu destroy` on a configuration with `lifecycle { destroy = false }` use `-suppress-forget-errors`?
   <details><summary>Answer</summary>Forgetting a resource is reported as an error ("Destroy was successful but left behind forgotten instances") and <code>tofu destroy</code> exits with status 1, even though it did what was configured. <code>-suppress-forget-errors</code> (1.12+) makes it exit 0.</details>

7. You want to move an S3 backend from DynamoDB locking to `use_lockfile`. Why not just replace `dynamodb_table` with `use_lockfile = true`?
   <details><summary>Answer</summary>During the rollout, users or pipelines on the old configuration would only lock DynamoDB, and users on the new one only the lock file, so they would not see each other's locks. Enable both, roll that out everywhere, then remove <code>dynamodb_table</code> and run <code>tofu init -reconfigure</code>. DynamoDB locking is not deprecated; <code>use_lockfile</code> is simply the preferred option.</details>

8. Why is a newer OpenTofu version described as a one-way upgrade for state?
   <details><summary>Answer</summary>Once the new version has written state, an older version may not be able to read it. That is why you take a <code>tofu state pull</code> backup first, raise the lower bound of the version constraint, and prefer rolling forward over rolling back.</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu releases on GitHub](https://github.com/opentofu/opentofu/releases): release notes and the changelog of every version
- [`CHANGELOG.md` on the main branch](https://github.com/opentofu/opentofu/blob/main/CHANGELOG.md) and [`RELEASE.md`](https://github.com/opentofu/opentofu/blob/main/RELEASE.md): changes in development and the release and support policy
- Release announcements: [1.7](https://opentofu.org/blog/opentofu-1-7-0/), [1.8](https://opentofu.org/blog/opentofu-1-8-0/), [1.9](https://opentofu.org/blog/opentofu-1-9-0/), [1.10](https://opentofu.org/blog/opentofu-1-10-0/), [1.11](https://opentofu.org/blog/opentofu-1-11-0), [1.12](https://opentofu.org/blog/opentofu-1-12-0), [1.13](https://opentofu.org/blog/opentofu-1-13-0)
- [S3 backend](https://opentofu.org/docs/language/settings/backends/s3/): `use_lockfile` and the DynamoDB migration
- [Dependency lock file](https://opentofu.org/docs/language/files/dependency-lock/)
- [Ephemerality](https://opentofu.org/docs/language/ephemerality/)
- [State encryption](https://opentofu.org/docs/language/state/encryption/)

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| Release cadence | No fixed schedule; a minor release every three to six months so far |
| Support | Read the first line of each series' `CHANGELOG.md`; 1.13 until 2027-08-01, 1.12 until 2027-02-01 |
| Changelog | Read UPGRADE NOTES of **every** version up to the target, patch releases too |
| 1.7–1.9 | Encryption, `removed`, provider functions; early evaluation, `.tofu` files, mocks; provider `for_each`, `-exclude` |
| 1.10–1.11 | OCI, `deprecated`, `use_lockfile`, short-circuit `&&`/`\|\|`; ephemeral values, `enabled` |
| 1.12–1.13 | `language` block, `const`, `destroy = false`, dynamic `prevent_destroy`, `-json-into`; `convert`, `assume*`, `errored.tfstate` |
| Version constraint | `language { compatible_with }`; `required_version` in `.tf` is ignored, use a `.tofu` file for older versions |
| Runbook | Read notes → bump everywhere → back up state → `init -upgrade` + lock diff → no-op plan → canary → roll out |
| Gotchas | WinRM fails at apply only; `base64gzip` diff; 32-bit and macOS minimums; S3 locking migration; `pg` mixed versions |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 18 — Capstone](../18-capstone/18-capstone.md)**

Bring everything together: design, build, test and upgrade a complete OpenTofu project from scratch.


[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
