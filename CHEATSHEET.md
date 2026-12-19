# OpenTofu 1.13 Cheat Sheet

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](LICENSE)
[![OpenTofu 1.13](https://img.shields.io/badge/OpenTofu-1.13-blue?logo=opentofu)](https://opentofu.org)
[![Reference](https://img.shields.io/badge/Type-Quick%20reference-informational)](#table-of-contents)

A short reference for the commands, flags, environment variables and HCL snippets used in this course. Every flag was checked against `tofu <command> -help` in OpenTofu 1.13.12. Each group links to the module that teaches it. See also the [Glossary](./GLOSSARY.md) and the [course README](./README.md).

---

## Table of Contents

- [Core Workflow](#core-workflow)
- [Init Flags](#init-flags)
- [Plan and Apply Flags](#plan-and-apply-flags)
- [State Commands](#state-commands)
- [Import, `moved` and `removed`](#import-moved-and-removed)
- [Workspaces](#workspaces)
- [Testing](#testing)
- [Providers and Lock File](#providers-and-lock-file)
- [Console, Format, Validate, Graph](#console-format-validate-graph)
- [Environment Variables](#environment-variables)
- [HCL Snippets](#hcl-snippets)
  - [Language block](#language-block)
  - [Providers and `terraform_data`](#providers-and-terraform_data)
  - [Lifecycle](#lifecycle)
  - [Variables: validation, `deprecated`, `const`, ephemeral](#variables-validation-deprecated-const-ephemeral)
  - [Ephemeral resources and write-only attributes](#ephemeral-resources-and-write-only-attributes)
  - [Conditions and `check`](#conditions-and-check)
  - [Provider `for_each` and `dynamic`](#provider-for_each-and-dynamic)
  - [State and plan encryption](#state-and-plan-encryption)
  - [Backends](#backends)
- [Useful Functions](#useful-functions)
- [Run the Course Checks](#run-the-course-checks)

---

## Core Workflow

```bash
tofu init                      # install providers and modules, set up the backend
tofu fmt -recursive            # format files
tofu validate                  # check syntax and consistency
tofu plan -out=tfplan          # show and save the changes
tofu apply tfplan              # apply exactly the saved plan
tofu destroy                   # remove everything (same as: tofu plan -destroy, then apply)
tofu output                    # show root outputs
tofu show                      # show the current state (or a plan file: tofu show tfplan)
tofu version                   # print the version
tofu -chdir=DIR plan           # run a command in another directory (global option, goes first)
tofu -help                     # list commands; tofu <command> -help for one command
```

Learn more: [Module 01 — The core workflow](./modules/01-introduction/01-introduction.md#the-core-workflow).

[↑ Back to TOC](#table-of-contents)

---

## Init Flags

| Flag | Effect |
|---|---|
| `-upgrade` | Install the newest provider and module versions the constraints allow |
| `-backend=false` | Skip backend setup (useful for `validate` and tests in CI) |
| `-backend-config=KEY=VALUE` or `=FILE` | Fill in a partial backend configuration; repeatable |
| `-reconfigure` | Reconfigure the backend and ignore the saved configuration |
| `-migrate-state` | Reconfigure the backend and migrate existing state |
| `-force-copy` | Answer "yes" to the state-copy prompts |
| `-lockfile=readonly` | Do not change the lock file (the only mode available) |
| `-plugin-dir=DIR` | Install providers only from this directory |
| `-from-module=SOURCE` | Copy a module into the directory before initializing |
| `-get=false` | Do not download modules |
| `-input=false` | Never prompt |
| `-lock-timeout=DURATION` / `-lock=false` | Control state locking |
| `-var 'name=value'`, `-var-file=FILE` | Set variables needed by early evaluation (1.9+) |
| `-test-directory=PATH` | Where test files live |

Learn more: [Module 02 — Initialising a project](./modules/02-installation/02-installation.md#initialising-a-project), [Module 09 — `tofu init` backend flags](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#tofu-init-backend-flags-and-lock-handling).

[↑ Back to TOC](#table-of-contents)

---

## Plan and Apply Flags

`tofu destroy` takes the same flags as `tofu apply`. Flags marked **plan** also work on `tofu plan`.

| Flag | Effect |
|---|---|
| `-out=FILE` (**plan**) | Save the plan; `tofu apply FILE` then applies it as is |
| `-var 'name=value'`, `-var-file=FILE` | Set variables; repeatable |
| `-target=ADDR` | Plan only this resource, module or instance and what it depends on |
| `-exclude=ADDR` (1.9+) | Plan everything except this and what depends on it |
| `-target-file=FILE`, `-exclude-file=FILE` (1.10+) | Read the addresses from a file |
| `-replace=ADDR` | Force replacement of one resource (instead of `tofu taint`) |
| `-refresh-only` | Only update state to match reality; propose no resource changes |
| `-refresh=false` | Skip the refresh step |
| `-destroy` (**plan**) | Plan in destroy mode |
| `-detailed-exitcode` (**plan**) | Exit code 0 = no changes, 1 = error, 2 = changes |
| `-generate-config-out=FILE` (**plan**) | Write configuration for `import` blocks that have no resource yet |
| `-auto-approve` (**apply**) | Do not ask for confirmation |
| `-input=false` | Never prompt |
| `-lock=false`, `-lock-timeout=DURATION` | Control state locking |
| `-parallelism=N` | Limit concurrent operations (default 10) |
| `-json` | Machine-readable output |
| `-json-into=FILE` (1.12+) | Keep the normal output **and** write the JSON log to a file |
| `-no-color`, `-compact-warnings`, `-concise` | Output control |
| `-show-sensitive` | Print sensitive values (1.9+) |
| `-consolidate-warnings=false`, `-consolidate-errors` | Control message grouping (1.9+) |
| `-deprecation=module:all\|local\|none` (1.12+) | Which deprecation warnings to show |
| `-suppress-forget-errors` | Hide the error that `tofu destroy` raises for resources that are only forgotten |

```bash
tofu plan -out=tfplan -detailed-exitcode        # in CI: 0 clean, 2 changes
tofu plan -replace=terraform_data.build
tofu plan -exclude=module.slow
tofu apply -refresh-only                         # accept real-world changes into state
tofu plan -json-into=plan.jsonl                  # human output on screen, JSON log in a file
```

Learn more: [Module 05 — Forcing replacement](./modules/05-state-management/05-state-management.md#forcing-replacement), [Targeting and excluding](./modules/05-state-management/05-state-management.md#targeting-and-excluding-resources), [Module 10 — Non-interactive runs](./modules/10-cicd-integration/10-cicd-integration.md#running-opentofu-non-interactively), [Module 17 — `-json-into`](./modules/17-whats-new-and-upgrades/17-whats-new-and-upgrades.md#try-it--json-into).

[↑ Back to TOC](#table-of-contents)

---

## State Commands

| Command | Effect |
|---|---|
| `tofu state list [-id=ID] [ADDR...]` | List resources in state |
| `tofu state show ADDR` | Show one resource (`-show-sensitive`, `-json` available) |
| `tofu state mv [-dry-run] SRC DST` | Rename or move an address in state |
| `tofu state rm [-dry-run] ADDR...` | Forget a resource without destroying it |
| `tofu state pull` | Print the current state to stdout |
| `tofu state push [-force] FILE` | Upload a state file |
| `tofu state replace-provider OLD NEW` | Change the provider address in state (`-auto-approve`) |
| `tofu force-unlock [-force] LOCK_ID` | Release a stuck lock |
| `tofu refresh` | Update state from reality (prefer `apply -refresh-only`) |
| `tofu taint ADDR` / `tofu untaint ADDR` | Mark or unmark for replacement (prefer `-replace`) |
| `tofu output [-json\|-raw] [NAME]` | Read outputs (`-raw` prints a plain string) |

Learn more: [Module 05 — State operations](./modules/05-state-management/05-state-management.md#state-operations), [Force-unlock](./modules/05-state-management/05-state-management.md#force-unlock), [Module 14 — State recovery](./modules/14-troubleshooting/14-troubleshooting.md#state-recovery).

[↑ Back to TOC](#table-of-contents)

---

## Import, `moved` and `removed`

```hcl
# Import an existing object (plan and apply bring it into state)
import {
  to = local_file.existing
  id = "./existing.txt"          # the ID format is provider-specific
}

# Import many with for_each (1.7+)
import {
  for_each = var.names
  to       = local_file.many[each.key]
  id       = "./${each.value}.txt"
}

# Rename without destroying
moved {
  from = local_file.old_name
  to   = local_file.new_name
}

# Stop managing, keep the real object (1.7+; lifecycle block 1.10+)
removed {
  from = local_file.legacy
  lifecycle {
    destroy = false
  }
}
```

```bash
tofu plan -generate-config-out=generated.tf   # draft code for import blocks
tofu import ADDR ID                            # imperative import (flags: -config, -var, -lock-timeout, ...)
```

Learn more: [Module 05 — Refactoring without destroying](./modules/05-state-management/05-state-management.md#refactoring-without-destroying-moved-removed-and-import), [Module 12 — Refactoring](./modules/12-advanced-patterns/12-advanced-patterns.md#refactoring-with-moved-and-removed) and [Import at scale](./modules/12-advanced-patterns/12-advanced-patterns.md#import-at-scale).

[↑ Back to TOC](#table-of-contents)

---

## Workspaces

```bash
tofu workspace list
tofu workspace show
tofu workspace new staging         # also selects it
tofu workspace select default
tofu workspace delete staging      # -force deletes a workspace that still has resources
```

In code: `terraform.workspace` holds the name. `TF_WORKSPACE=staging` selects a workspace for one command.

Learn more: [Module 07 — Workspace CLI commands](./modules/07-workspaces/07-workspaces.md#workspace-cli-commands).

[↑ Back to TOC](#table-of-contents)

---

## Testing

```bash
tofu test                              # run every *.tftest.hcl (and files in tests/)
tofu test -filter=tests/unit.tftest.hcl
tofu test -verbose                     # print the plan or state of each run block
tofu test -json                        # machine-readable results
tofu test -test-directory=checks
tofu test -var 'size=3' -var-file=ci.tfvars
tofu validate -no-tests                # validate without the test files
```

```hcl
# unit.tftest.hcl
mock_provider "random" {}                       # 1.8+: no real provider needed

run "defaults_are_valid" {
  command = plan
  variables {
    name = "demo"
  }
  assert {
    condition     = output.name == "demo"
    error_message = "name must be passed through"
  }
}

run "rejects_empty_name" {
  command = plan
  variables {
    name = ""
  }
  expect_failures = [var.name]                  # the test passes only if validation fails
}
```

Learn more: [Module 11 — Running tests](./modules/11-testing/11-testing.md#running-tests), [Mocks and overrides](./modules/11-testing/11-testing.md#mocks-and-overrides), [`expect_failures`](./modules/11-testing/11-testing.md#testing-failures-with-expect_failures).

[↑ Back to TOC](#table-of-contents)

---

## Providers and Lock File

```bash
tofu providers                                          # tree of provider requirements
tofu providers schema -json                             # provider schemas
tofu providers lock -platform=linux_amd64 -platform=darwin_arm64   # checksums for more platforms
tofu providers lock -fs-mirror=./mirror                 # take checksums from a filesystem mirror
tofu providers lock -net-mirror=https://mirror.example/ # ... or a network mirror
tofu providers lock -oci-mirror='...'                   # ... or an OCI mirror template (1.13+)
tofu providers mirror -platform=linux_amd64 ./mirror    # download providers into a directory
tofu init -upgrade                                      # move to the newest allowed versions
tofu init -lockfile=readonly                            # fail instead of changing the lock file
```

Registry remap: since 1.10 OpenTofu reads `registry.terraform.io` entries in a lock file as `registry.opentofu.org`.

Learn more: [Module 02 — The lock file](./modules/02-installation/02-installation.md#terraformlockhcl--the-lock-file), [Lock files across platforms](./modules/02-installation/02-installation.md#lock-files-across-platforms), [Module 16 — The dependency lock file](./modules/16-migrating-from-terraform/16-migrating-from-terraform.md#the-dependency-lock-file).

[↑ Back to TOC](#table-of-contents)

---

## Console, Format, Validate, Graph

```bash
tofu console                          # REPL; try: upper("a"), cidrsubnet("10.0.0.0/16", 8, 1)
echo 'length(var.names)' | tofu console
tofu fmt -check -recursive -diff      # CI mode: fail if anything needs formatting
tofu fmt -write=false -list=false -diff
tofu validate -json                   # machine-readable result
tofu graph -type=plan | dot -Tsvg > graph.svg     # Graphviz
tofu show -json tfplan | jq .         # plan as JSON
tofu show -json -config               # the configuration as JSON (1.11+)
tofu get -update                      # re-download modules
```

Learn more: [Module 08 — `tofu console`](./modules/08-functions-and-expressions/08-functions-and-expressions.md#tofu-console-as-a-function-playground), [Module 14 — Debugging tools](./modules/14-troubleshooting/14-troubleshooting.md#debugging-tools).

[↑ Back to TOC](#table-of-contents)

---

## Environment Variables

| Variable | Effect |
|---|---|
| `TF_LOG` | Log level: `TRACE`, `DEBUG`, `INFO`, `WARN`, `ERROR` |
| `TF_LOG_PATH` | Write the log to a file |
| `TF_VAR_name` | Set the input variable `name` |
| `TF_CLI_ARGS` | Extra arguments for every command |
| `TF_CLI_ARGS_plan` | Extra arguments for `plan` only (also `_apply`, `_init`, ...) |
| `TF_ENCRYPTION` | Encryption configuration (see below) |
| `TF_PLUGIN_CACHE_DIR` | Shared provider cache directory |
| `TF_IN_AUTOMATION` | Adjusts output wording for CI; does **not** stop prompts |
| `TF_INPUT=0` | Same as `-input=false` |
| `TF_WORKSPACE` | Select a workspace |
| `TF_DATA_DIR` | Where `.terraform/` lives |
| `TF_CLI_CONFIG_FILE` | Path to the CLI configuration file (`.tofurc`) |

There is no `TOFU_` alias for these.

```bash
export TF_LOG=DEBUG TF_LOG_PATH=./tofu.log
export TF_CLI_ARGS_plan="-lock-timeout=60s"
export TF_PLUGIN_CACHE_DIR="$HOME/.cache/tofu-plugins"
```

Learn more: [Module 02 — Environment variables reference](./modules/02-installation/02-installation.md#environment-variables-reference), [Module 14 — `TF_LOG`](./modules/14-troubleshooting/14-troubleshooting.md#detailed-logs-tf_log).

[↑ Back to TOC](#table-of-contents)

---

## HCL Snippets

### Language block

```hcl
language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}
```

Since 1.12, `required_version` in a `.tf` file is ignored. Put it in a `.tofu` file only if you must support 1.8–1.11.

Learn more: [Module 02 — Declaring the OpenTofu version](./modules/02-installation/02-installation.md#declaring-the-opentofu-version).

### Providers and `terraform_data`

```hcl
terraform {
  required_providers {
    local  = { source = "hashicorp/local", version = "~> 2.5" }
    random = { source = "hashicorp/random", version = "~> 3.6" }
  }
}

resource "terraform_data" "build" {
  input            = var.build_version
  triggers_replace = [var.build_version]   # replace when this changes
}
```

Learn more: [Module 03 — `terraform_data`](./modules/03-providers-and-resources/03-providers-and-resources.md#the-terraform_data-resource).

### Lifecycle

```hcl
resource "local_file" "example" {
  filename = "${path.module}/example.txt"
  content  = "hello"

  lifecycle {
    enabled               = var.create_file                 # 1.11+: off = no instance
    prevent_destroy       = terraform.workspace == "prod"   # 1.12+: may be an expression
    create_before_destroy = true
    ignore_changes        = [content]
    replace_triggered_by  = [terraform_data.build]
    # destroy = false                                       # 1.12+: forget instead of destroy
  }
}
```

Learn more: [Module 03 — Lifecycle meta-argument](./modules/03-providers-and-resources/03-providers-and-resources.md#lifecycle-meta-argument), [Module 12 — Advanced lifecycle control](./modules/12-advanced-patterns/12-advanced-patterns.md#advanced-lifecycle-control).

### Variables: validation, `deprecated`, `const`, ephemeral

```hcl
variable "name" {
  type = string
  validation {
    condition     = length(var.name) > 0
    error_message = "name must not be empty"
  }
}

variable "old_name" {
  type       = string
  default    = ""
  deprecated = "Use name instead."     # 1.10+
}

variable "module_version" {
  type    = string
  default = "v2"
  const   = true                       # 1.12+: usable in module source and backend
}

variable "api_token" {
  type      = string
  ephemeral = true                     # 1.11+: never stored in state or plan
  sensitive = true
}
```

Learn more: [Module 04 — Validation rules](./modules/04-variables-and-outputs/04-variables-and-outputs.md#validation-rules), [`deprecated` and `const`](./modules/04-variables-and-outputs/04-variables-and-outputs.md#variable-lifecycle-arguments-deprecated-and-const), [Ephemeral values](./modules/04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-values-and-write-only-attributes).

### Ephemeral resources and write-only attributes

```hcl
ephemeral "random_password" "db" {
  length = 24
}

resource "aws_db_instance" "main" {            # illustrative: needs a provider with _wo attributes
  password_wo         = ephemeral.random_password.db.result
  password_wo_version = 1                      # bump to rotate
}
```

### Conditions and `check`

```hcl
resource "local_file" "cfg" {
  filename = "${path.module}/cfg.txt"
  content  = var.content
  lifecycle {
    precondition {
      condition     = length(var.content) > 0
      error_message = "content must not be empty"
    }
    postcondition {
      condition     = self.content_md5 != ""
      error_message = "file was not written"
    }
  }
}

check "config_present" {
  data "local_file" "cfg" {
    filename = "${path.module}/cfg.txt"
  }
  assert {
    condition     = length(data.local_file.cfg.content) > 0
    error_message = "cfg.txt is empty"       # a warning, not an error
  }
}
```

Learn more: [Module 03 — Custom conditions](./modules/03-providers-and-resources/03-providers-and-resources.md#custom-conditions-preview), [Module 12 — `check` blocks](./modules/12-advanced-patterns/12-advanced-patterns.md#check-blocks-with-scoped-data-sources).

### Provider `for_each` and `dynamic`

```hcl
provider "aws" {                                # illustrative
  alias    = "by_region"
  for_each = toset(["eu-west-1", "us-east-1"])  # 1.9+
  region   = each.key
}

resource "aws_s3_bucket" "b" {
  for_each = toset(["eu-west-1", "us-east-1"])
  provider = aws.by_region[each.key]
}

dynamic "rule" {                                # inside a resource that has `rule` blocks
  for_each = var.rules
  content {
    name = rule.value.name
  }
}
```

Learn more: [Module 03 — Provider `for_each`](./modules/03-providers-and-resources/03-providers-and-resources.md#provider-for_each-19), [Module 08 — `dynamic` blocks](./modules/08-functions-and-expressions/08-functions-and-expressions.md#dynamic-blocks).

### State and plan encryption

```hcl
terraform {
  encryption {
    key_provider "pbkdf2" "main" {
      passphrase = var.passphrase               # 16+ characters; early evaluation (1.8+)
    }
    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }
    state {
      method   = method.aes_gcm.main
      enforced = true                           # refuse unencrypted data
    }
    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
  }
}
```

To migrate an existing state, declare `method "unencrypted" "migrate" {}` and add `fallback { method = method.unencrypted.migrate }` inside `state` and `plan`, with `enforced` off. `TF_ENCRYPTION` takes the same blocks without the `terraform { encryption { } }` wrapper:

```bash
export TF_ENCRYPTION='
key_provider "pbkdf2" "main" { passphrase = "change-me-at-least-16-chars" }
method "aes_gcm" "main" { keys = key_provider.pbkdf2.main }
state { method = method.aes_gcm.main }
plan  { method = method.aes_gcm.main }'
```

Learn more: [Module 09 — State encryption basics](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#state-encryption-basics-opentofu-17), [Module 15 — `TF_ENCRYPTION`](./modules/15-security-and-policy/15-security-and-policy.md#tf_encryption-keeping-keys-out-of-the-code).

### Backends

```hcl
terraform {
  backend "s3" {
    bucket       = "my-state"
    key          = "app/terraform.tfstate"
    region       = "eu-west-1"
    use_lockfile = true                         # 1.10+: lock file in the bucket, no DynamoDB
  }
}
```

```bash
tofu init -backend-config=backend.hcl           # partial configuration
tofu init -migrate-state                         # move state to a new backend
```

Learn more: [Module 09 — S3 backend](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#s3-backend), [Locking with `use_lockfile`](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md#locking-with-use_lockfile).

[↑ Back to TOC](#table-of-contents)

---

## Useful Functions

| Need | Example |
|---|---|
| Try, then fall back | `try(var.cfg.port, 8080)`, `can(regex("^a", var.s))` |
| Merge maps | `merge(local.defaults, var.overrides)` |
| Loop to list or map | `[for k, v in var.m : "${k}=${v}"]`, `{ for s in var.names : s => upper(s) }` |
| Template a file | `templatefile("${path.module}/t.tftpl", { name = var.name })` |
| JSON and YAML | `jsonencode(obj)`, `jsondecode(str)`, `yamlencode(obj)` |
| Files | `file("x.txt")`, `fileexists("x.txt")`, `abspath(path.module)` |
| Convert types (1.13+) | `convert(["a"], set(string))` |
| Assume a value (1.13+) | `assumenotnull(x)`, `assumeequal(x, "y")` |
| Provider-defined (1.7+) | `provider::local::direxists("dir")` |
| Drop an ephemeral value (1.11+) | `ephemeralasnull(var.token)` |

Learn more: [Module 08 — Functions & Expressions](./modules/08-functions-and-expressions/08-functions-and-expressions.md).

[↑ Back to TOC](#table-of-contents)

---

## Run the Course Checks

```bash
scripts/check.sh                          # all checks in a rootless Podman container
scripts/check.sh --only fmt --module 05   # one step, one module
podman run --rm ghcr.io/opentofu/opentofu:1.13.12 version   # OpenTofu without installing it
```

Learn more: [README — Validating the Course](./README.md#validating-the-course).

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
