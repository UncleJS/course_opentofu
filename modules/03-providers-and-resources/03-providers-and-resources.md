# Module 03 — Providers & Resources

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-03-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Beginner-green)](.)
[![Time](https://img.shields.io/badge/Time-90%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
- [What is a Provider?](#what-is-a-provider)
  - [Provider Source Addresses](#provider-source-addresses)
  - [Provider Schema](#provider-schema)
  - [Who Publishes Providers](#who-publishes-providers)
- [Provider Configuration Deep-Dive](#provider-configuration-deep-dive)
  - [`required_providers`](#required_providers)
  - [Basic Provider Configuration](#basic-provider-configuration)
  - [Provider Aliases](#provider-aliases)
  - [Provider `for_each` (1.9+)](#provider-for_each-19)
  - [`configuration_aliases` in Modules](#configuration_aliases-in-modules)
- [The `terraform_data` Resource](#the-terraform_data-resource)
  - [Legacy: `null_resource`](#legacy-null_resource)
- [Provisioners](#provisioners)
  - [`connection` Blocks and Remote Provisioners](#connection-blocks-and-remote-provisioners)
- [The `local` Provider](#the-local-provider)
  - [`local_file`](#local_file)
  - [`local_sensitive_file`](#local_sensitive_file)
  - [Templates](#templates)
  - [Path Values](#path-values)
- [The `random` Provider](#the-random-provider)
  - [Keepers — Controlling Regeneration](#keepers--controlling-regeneration)
- [Resource Meta-Arguments](#resource-meta-arguments)
  - [`depends_on` — Explicit Dependencies](#depends_on--explicit-dependencies)
  - [`count` — Numbered Instances](#count--numbered-instances)
  - [`for_each` — Keyed Instances](#for_each--keyed-instances)
  - [`provider` — Choose a Provider Configuration](#provider--choose-a-provider-configuration)
- [Lifecycle Meta-Argument](#lifecycle-meta-argument)
  - [`create_before_destroy` and `replace_triggered_by`](#create_before_destroy-and-replace_triggered_by)
  - [`prevent_destroy`](#prevent_destroy)
  - [`ignore_changes`](#ignore_changes)
  - [`enabled` (1.11+)](#enabled-111)
  - [`destroy = false` (1.12+)](#destroy--false-112)
- [Custom Conditions (Preview)](#custom-conditions-preview)
- [Data Sources](#data-sources)
  - [When Is a Data Source Read?](#when-is-a-data-source-read)
- [Provider-Defined Functions](#provider-defined-functions)
- [Internals: The Resource Lifecycle over gRPC](#internals-the-resource-lifecycle-over-grpc)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Create Local Files](#exercise-1--easy-create-local-files)
  - [Exercise 2 — Medium: for_each with random_pet](#exercise-2--medium-for_each-with-random_pet)
  - [Exercise 3 — Hard: terraform_data Trigger Chain](#exercise-3--hard-terraform_data-trigger-chain)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Resources and providers are the core building blocks of every OpenTofu configuration. This module shows how providers are found, configured and versioned, how the built-in `terraform_data` resource and the `local` and `random` providers work, and how meta-arguments control the lifecycle of every resource.

**Learning objectives.** By the end of this module you will be able to:

- Explain how providers work as separate plugin processes talking gRPC to OpenTofu
- Declare providers with `required_providers`, configure aliases and use provider `for_each` (1.9+)
- Use `terraform_data` (and recognise the legacy `null_resource`), provisioners, `local_file` and the `random_*` resources
- Apply the meta-arguments `depends_on`, `count`, `for_each`, `provider` and `lifecycle`, including `enabled` (1.11+) and `destroy = false` (1.12+)
- Add preconditions, postconditions and `check` blocks
- Explain when a data source is read during plan and when during apply
- Call provider-defined functions such as `provider::local::direxists()`

**Prerequisites:**

- [Module 01](../01-introduction/01-introduction.md) and [Module 02](../02-installation/02-installation.md) completed
- OpenTofu 1.13 installed (`tofu version`)

The worked example is in [`examples/`](examples/) (see [`examples/README.md`](examples/README.md)). Every snippet below that refers to "the example" comes from there, and every output shown was produced with OpenTofu 1.13.12, `hashicorp/local` 2.9.1 and `hashicorp/random` 3.9.1.

[↑ Back to TOC](#table-of-contents)

---

## What is a Provider?

A **provider** is a plugin that implements the API integration for a specific platform or service. Providers:

- Declare which resource types, data sources, ephemeral resources and functions exist (e.g., `local_file`, `random_pet`)
- Implement planning, creating, reading, updating, deleting and importing for each resource type
- Handle authentication, API calls, and response parsing
- Run as separate OS processes, communicating with OpenTofu core via gRPC

```mermaid
flowchart LR
    CLI["tofu (core)"] -- "gRPC" --> L["provider: hashicorp/local"]
    CLI -- "gRPC" --> R["provider: hashicorp/random"]
    L --> FS[(Local filesystem)]
    R --> RNG[(Random generator)]
    CLI --> S[(State)]
```

### Provider Source Addresses

Every provider has a source address `[hostname/]namespace/type`:

```
hashicorp/local    → registry.opentofu.org/hashicorp/local
hashicorp/random   → registry.opentofu.org/hashicorp/random
cloudflare/cloudflare → registry.opentofu.org/cloudflare/cloudflare
```

The hostname `registry.opentofu.org` is implied when omitted. The OpenTofu Registry serves the same namespaces and provider releases you know from the Terraform ecosystem, so existing `source` addresses keep working. You can search it at [search.opentofu.org](https://search.opentofu.org/).

### Provider Schema

When you run `tofu init`, OpenTofu downloads the provider binary. When a command needs it, OpenTofu starts the provider and asks for its schema: every resource type, data source, ephemeral resource and function, and every attribute (type, required/optional/computed, sensitive).

```bash
tofu providers schema -json | jq '.provider_schemas["registry.opentofu.org/hashicorp/local"].resource_schemas | keys'
```

> **Under the hood:** the schema comes from the provider's `GetProviderSchema` gRPC call. OpenTofu uses it to validate your HCL before sending any requests.

### Who Publishes Providers

| Kind | Example | Notes |
|---|---|---|
| Maintained by the platform vendor or HashiCorp | `hashicorp/aws`, `hashicorp/random`, `cloudflare/cloudflare` | The source code is open (MPL-2.0 for the HashiCorp ones); the OpenTofu Registry serves the same releases |
| Community | `kreuzwerker/docker`, `loafoe/ssh` | Check maintenance activity and signing keys before relying on one |
| In-house | `registry.example.com/acme/platform` | Private registry, network mirror or `filesystem_mirror` |

The "Official / Partner / Community" badges are a Terraform Registry concept; the OpenTofu Registry does not use those tiers. Supply-chain checks for providers are covered in [Module 15](../15-security-and-policy/15-security-and-policy.md).

[↑ Back to TOC](#table-of-contents)

---

## Provider Configuration Deep-Dive

### `required_providers`

The `required_providers` block is the authoritative declaration of what providers a module needs. From the example's `versions.tf`:

```hcl
language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
    # Built-in provider: needed only to call provider::terraform::* functions.
    terraform = {
      source = "terraform.io/builtin/terraform"
    }
  }
}
```

> **Version pinning note:** since OpenTofu 1.12, `required_version` is only enforced in `.tofu` files; in a `.tf` file it is silently ignored (verified with 1.13.12). The `language { compatible_with { opentofu = ">= 1.13.0" } }` block above is what enforces the version — see [Module 02 — Declaring the OpenTofu Version](../02-installation/02-installation.md#declaring-the-opentofu-version).

If you leave a provider out, OpenTofu still infers `hashicorp/<name>` from the resource type prefix and still writes `.terraform.lock.hcl`. The real risks are:

- **Wrong namespace.** A provider that is not under `hashicorp/` (for example `cloudflare/cloudflare`) cannot be inferred and `tofu init` fails or fetches the wrong thing.
- **No version constraint.** The first `init` picks whatever is newest. The lock file pins it afterwards, but `tofu init -upgrade` or a missing lock file can jump a major version.

Version constraints and the lock file are covered in [Module 02](../02-installation/02-installation.md).

### Basic Provider Configuration

```hcl
# The local provider takes no arguments; an empty block is optional.
provider "local" {}
```

Most providers need configuration (credentials, region, endpoint). Never put secrets in provider blocks as literals: use environment variables or [ephemeral values](../04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-values-and-write-only-attributes).

### Provider Aliases

Use an alias when you need more than one configuration of the same provider (two regions, two accounts):

```hcl
provider "local" {
  alias = "mirror"
}

resource "local_file" "mirror" {
  provider = local.mirror

  filename        = "${var.output_dir}/mirror/index-copy.txt"
  content         = local_file.index.content
  file_permission = "0644"
}
```

> The `local` provider has no configuration arguments, so both configurations behave the same. With a cloud provider you would set `region` or credentials differently in each block.

### Provider `for_each` (1.9+)

Since OpenTofu 1.9 a provider block can create several **instances** from one block. From the example:

```hcl
provider "local" {
  alias    = "per_env"
  for_each = var.environments
}

resource "local_file" "per_env_marker" {
  for_each = toset(var.marker_environments)
  provider = local.per_env[each.key]

  filename        = "${var.output_dir}/markers/${each.key}.marker"
  content         = "written by local.per_env[\"${each.key}\"]\n"
  file_permission = "0644"
}
```

Rules:

- The provider block needs an `alias`; resources select an instance with `provider = local.per_env[each.key]`.
- The `for_each` value must be known before planning (variables, locals, literals — not resource attributes).
- A provider instance must outlive its resources by one plan/apply, because OpenTofu needs it to destroy them. If the resource uses the **same** collection as the provider, OpenTofu warns (real output):

```
Warning: Provider configuration for_each matches resource

  on meta.tf line 39, in resource "local_file" "per_env_marker":
  39:   for_each = var.environments

This provider configuration uses the same for_each expression as a resource,
which means that subsequent removal of elements from this collection would
cause a planning error.

OpenTofu relies on a provider instance to destroy resource instances that are
associated with it, and so the provider instance must outlive all of its
resource instances by at least one plan/apply round. ...
```

The example avoids this by iterating the resource over `var.marker_environments`, a validated **subset** of the provider keys. To retire an environment, first remove it from `marker_environments` (apply destroys the marker), then remove it from `environments`.

### `configuration_aliases` in Modules

A reusable module that needs aliased providers declares them, and the caller passes them in with `providers = { ... }` (see [Module 06](../06-modules/06-modules.md)):

```hcl
terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      version               = "~> 6.0"
      configuration_aliases = [aws.primary, aws.replica]
    }
  }
}
```

[↑ Back to TOC](#table-of-contents)

---

## The `terraform_data` Resource

`terraform_data` is built into OpenTofu (provider `terraform.io/builtin/terraform`), so it needs no download and no `required_providers` entry. It does nothing by itself; you use it to:

- hold a value in state that other resources can depend on (`input` → `output`),
- force replacement when something changes (`triggers_replace`), and
- run [provisioners](#provisioners) at the right moment.

From the example's `terraform_data.tf`:

```hcl
resource "terraform_data" "build" {
  # Any change to triggers_replace replaces this resource (and re-runs its
  # creation-time provisioners).
  triggers_replace = [var.build_version]

  # input is stored in state and copied to the read-only `output` attribute.
  input = {
    version      = var.build_version
    environments = keys(var.environments)
  }

  provisioner "local-exec" {
    command = "echo \"build ${self.input.version} for ${join(",", self.input.environments)}\" >> ${var.output_dir}/build.log"
  }

  depends_on = [local_file.index]
}
```

| Argument / attribute | Meaning |
|---|---|
| `triggers_replace` | Any value; a change replaces the resource |
| `input` | Any value; a change updates `output` (in place, no replacement) |
| `output` | Read-only copy of `input`; unknown until apply if `input` changes |
| `id` | Random UUID set at create time |

`terraform_data` is also a convenient target for `replace_triggered_by` (see [Lifecycle](#lifecycle-meta-argument)), because a plain variable cannot be referenced there.

### Legacy: `null_resource`

Older code uses `null_resource` from the `hashicorp/null` provider with a `triggers` map of strings. `terraform_data` replaces it: no extra provider, any value type in `triggers_replace`. To migrate state without recreating anything, use a `moved` block (cross-type moves from `null_resource` to `terraform_data` are supported; see [Module 05](../05-state-management/05-state-management.md)):

```hcl
resource "terraform_data" "build" {
  triggers_replace = { v = "1" } # same value the old `triggers` map had
}

moved {
  from = null_resource.build
  to   = terraform_data.build
}
```

Verified with 1.13.12: the plan shows `# null_resource.build has moved to terraform_data.build` and `Plan: 0 to add, 0 to change, 0 to destroy.`

[↑ Back to TOC](#table-of-contents)

---

## Provisioners

Provisioners run a command or copy a file as part of creating (or destroying) a resource. They are a **last resort**: OpenTofu cannot plan what a script will do, and the result is not tracked in state.

| Provisioner | Runs on | Typical use |
|---|---|---|
| `local-exec` | the machine running `tofu` | call a CLI, notify a webhook, write a local log |
| `file` | the remote host (via `connection`) | copy a file or directory |
| `remote-exec` | the remote host (via `connection`) | run commands over SSH |

```hcl
resource "terraform_data" "notify" {
  triggers_replace = [local_file.index.content]

  provisioner "local-exec" {
    command     = "echo \"index changed\" >> ${path.module}/output/notify.log"
    interpreter = ["/bin/sh", "-c"] # optional
    working_dir = path.module       # optional
    environment = {                 # optional; added to the process environment
      LEVEL = "info"
    }
    on_failure = fail # default; `continue` ignores the error
  }

  provisioner "local-exec" {
    when    = destroy # runs when the resource is destroyed
    command = "echo \"destroyed ${self.id}\""
  }
}
```

Behaviour to know:

- Creation-time provisioners run **only when the resource is created** (or replaced), not on every apply. Pair them with `terraform_data` and `triggers_replace` to re-run them on purpose.
- Destroy-time provisioners can only refer to `self`, `count.index` and `each.key` (not other resources or variables).
- If a creation-time provisioner fails, the resource is marked **tainted** and replaced on the next apply. Real output:

```
terraform_data.job (local-exec): Executing: ["/bin/sh" "-c" "exit 3"]
Error: local-exec provisioner error
  with terraform_data.job,
  on main.tf line 2, in resource "terraform_data" "job":
   2:   provisioner "local-exec" {
Error running command 'exit 3': exit status 3. Output:
```

```
  # terraform_data.job is tainted, so it must be replaced
Plan: 1 to add, 0 to change, 1 to destroy.
```

### `connection` Blocks and Remote Provisioners

`file` and `remote-exec` need a `connection` block (on the resource or the provisioner):

```hcl
connection {
  type        = "ssh"
  host        = self.public_ip
  user        = "admin"
  private_key = file("~/.ssh/id_ed25519")
}
```

The `winrm` connection type was deprecated in 1.12 and the 1.13 changelog lists it as no longer supported; `tofu validate` in 1.13.12 still prints `Warning: WinRM connection type is deprecated`. Use SSH (modern Windows ships OpenSSH).

**Prefer alternatives:** cloud-init/user data for first boot, configuration management (Ansible) for ongoing configuration, image builders (Packer) for baked images, and native provider resources wherever they exist. Values in `connection` blocks and provisioners may be [ephemeral](../04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-values-and-write-only-attributes), which keeps passwords and keys out of state.

[↑ Back to TOC](#table-of-contents)

---

## The `local` Provider

The `hashicorp/local` provider manages files on the local filesystem — perfect for provider-agnostic course examples.

### `local_file`

```hcl
resource "local_file" "env_config" {
  for_each = var.environments

  filename = "${var.output_dir}/${each.key}-config.txt"
  content  = <<-EOT
    Environment : ${each.key}
    Description : ${each.value}
    Codename    : ${random_pet.env_name[each.key].id}
  EOT

  file_permission = "0644"
}
```

- `local_file` creates missing parent directories (mode `directory_permission`, default `0777`).
- `file_permission` defaults to `"0777"` (subject to your umask), so set it explicitly.
- Changing `content` or `filename` **replaces** the file (`# forces replacement` in the plan).
- If someone deletes the file, the next plan creates it again.

### `local_sensitive_file`

Same as `local_file`, but `content` is sensitive (shown as `(sensitive value)`), and `file_permission` and `directory_permission` default to `0700`:

```hcl
resource "local_sensitive_file" "app_credentials" {
  filename        = "${var.output_dir}/app-credentials.txt"
  content         = "password=${random_password.app.result}\n"
  file_permission = "0600"
}
```

The content is still stored in the state file. See [Module 04 — Sensitive Values](../04-variables-and-outputs/04-variables-and-outputs.md#sensitive-values).

### Templates

`templatefile()` renders a file with variables. Templates support `%{ if }` and `%{ for }` directives, and `~` trims whitespace next to a directive. The example's `templates/index.tpl`:

```
Environment Index
=================
%{ for env, desc in environments ~}
[${env}]
  Description : ${desc}
  Codename    : ${pet_names[env]}
  Config file : ${files[env]}

%{ endfor ~}
```

```hcl
resource "local_file" "index" {
  filename = "${var.output_dir}/index.txt"

  content = templatefile("${path.module}/templates/index.tpl", {
    environments = var.environments
    pet_names    = { for k, v in random_pet.env_name : k => v.id }
    files        = { for k, v in local_file.env_config : k => v.filename }
  })

  file_permission = "0644"
}
```

### Path Values

| Expression | Value |
|---|---|
| `path.module` | Path of the module that contains the expression, **relative** to the working directory (`.` in the root module) |
| `path.root` | Path of the root module, relative to the working directory |
| `path.cwd` | Absolute path of the working directory |

`path.module` and `path.root` are relative, so `local_file.x.filename` is a relative path too. Wrap it in `abspath()` when you need an absolute path (the example's `index_path` output does this). Use `path.module` to find files that ship **with** a module (templates, scripts).

[↑ Back to TOC](#table-of-contents)

---

## The `random` Provider

The `hashicorp/random` provider generates random values. Values are generated **once**, stored in state, and do not change on later applies unless the resource is replaced (for example because `keepers` changed).

| Resource | Result | Use |
|---|---|---|
| `random_pet` | `happy-dolphin` | readable names |
| `random_id` | `.hex`, `.dec`, `.b64_url`, `.b64_std` | unique suffixes |
| `random_string` | random characters (not sensitive) | non-secret identifiers |
| `random_password` | random characters, **`result` is sensitive**, plus `bcrypt_hash` | secrets |
| `random_integer` | number in `[min, max]` | ports, weights |
| `random_uuid` | UUID | deployment IDs |
| `random_shuffle` | shuffled list (`result_count` items) | rollout order |

From the example's `random.tf`:

```hcl
resource "random_password" "app" {
  length           = 24
  special          = true
  override_special = "!#%*-_"

  keepers = {
    # Rotate the password by bumping build_version.
    build = var.build_version
  }
}

resource "random_uuid" "deployment" {}

resource "random_shuffle" "canary_order" {
  input        = keys(var.environments)
  result_count = 2
}
```

### Keepers — Controlling Regeneration

`keepers` is a map of arbitrary strings. When any value changes, the random resource is replaced and a new value is generated. Without keepers the value never changes once created. In the example, bumping `build_version` rotates the password (real plan excerpt):

```
  # random_password.app must be replaced
      ~ keepers          = { # forces replacement
```

> Use `random_password`, not `random_string`, for anything secret: only `random_password.result` is marked sensitive. Both are stored in state; to keep a generated secret out of state, use the `ephemeral "random_password"` resource (1.11+, [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-resources)).

[↑ Back to TOC](#table-of-contents)

---

## Resource Meta-Arguments

Meta-arguments are accepted by **all** resources regardless of provider: `depends_on`, `count`, `for_each`, `provider` and `lifecycle` (next section).

### `depends_on` — Explicit Dependencies

OpenTofu builds its dependency graph from references. `depends_on` adds an edge that no reference expresses — for example, a provisioner that reads a file written by another resource:

```hcl
resource "terraform_data" "build" {
  # ...
  provisioner "local-exec" {
    command = "echo ... >> ${var.output_dir}/build.log"
  }

  # The index file must exist before the provisioner writes next to it.
  depends_on = [local_file.index]
}
```

> **Best practice:** prefer references. `depends_on` hides why the dependency exists, and on data sources it postpones the read to apply time (see [Data Sources](#data-sources)).

### `count` — Numbered Instances

```hcl
resource "local_file" "note" {
  count = var.note_count

  filename        = "${var.output_dir}/notes/note-${count.index}.txt"
  content         = "I am note number ${count.index}\n"
  file_permission = "0644"
}

output "note_paths" {
  value = local_file.note[*].filename # splat: all instances
}
```

- Instances are addressed by number: `local_file.note[0]`, `local_file.note[1]`.
- Removing an element from the **middle** of a list shifts every later index, so those instances are replaced.
- `count = var.enabled ? 1 : 0` is the classic way to make a resource optional; since 1.11 [`lifecycle { enabled = ... }`](#enabled-111) is clearer.

### `for_each` — Keyed Instances

```hcl
resource "local_file" "env_config" {
  for_each = var.environments # map(string)
  filename = "${var.output_dir}/${each.key}-config.txt"
  content  = each.value
}

output "env_config_paths" {
  value = { for k, v in local_file.env_config : k => v.filename }
}
```

Rules for the `for_each` value:

- It must be a **map** or a **set of strings**. Convert lists with `toset(...)`.
- The keys must be **known at plan time**: they cannot come from attributes that are computed during apply (`Invalid for_each argument`). Values may be unknown.
- It cannot be **sensitive**, because the keys become part of resource addresses.

| Feature | `count` | `for_each` |
|---|---|---|
| Instance key | Integer | String (map key or set element) |
| Removing one item | Re-indexes later items | Removes only that key |
| Good for | N identical copies, on/off | Named, distinct objects |
| Inside the block | `count.index` | `each.key`, `each.value` |

### `provider` — Choose a Provider Configuration

```hcl
resource "local_file" "mirror" {
  provider = local.mirror # an aliased configuration
  # ...
}

resource "local_file" "per_env_marker" {
  for_each = toset(var.marker_environments)
  provider = local.per_env[each.key] # an instance of a for_each provider (1.9+)
  # ...
}
```

[↑ Back to TOC](#table-of-contents)

---

## Lifecycle Meta-Argument

The `lifecycle` block changes how OpenTofu creates, updates and destroys a resource.

```hcl
resource "local_file" "release_notes" {
  filename        = "${var.output_dir}/release-notes.txt"
  content         = "Release ${var.build_version}\n"
  file_permission = "0644"

  lifecycle {
    create_before_destroy = true
    replace_triggered_by  = [terraform_data.build]
  }
}
```

| Option | Since | Effect |
|---|---|---|
| `create_before_destroy = true` | — | When replacing, create the new object first, then destroy the old (`+/-` instead of `-/+`) |
| `prevent_destroy = true` | — | Any plan that would destroy this resource fails. Since 1.12 the value may come from a variable |
| `ignore_changes = [attr, ...]` or `all` | — | Differences in these arguments are not planned as updates |
| `replace_triggered_by = [ref, ...]` | — | Replace this resource when a referenced resource (or one of its attributes) changes. Since 1.12 also when the referenced resource is replaced |
| `enabled = bool` | 1.11 | `false` means the resource has no instance; an existing one is destroyed |
| `destroy = false` | 1.12 | When the resource leaves the configuration or is destroyed, **forget** it (remove from state) instead of destroying it |
| `precondition` / `postcondition` | — | See [Custom Conditions](#custom-conditions-preview) |

### `create_before_destroy` and `replace_triggered_by`

Bumping `build_version` in the example replaces `terraform_data.build`, which replaces `release_notes` through `replace_triggered_by`. Real plan excerpt (`tofu plan -var build_version=1.1.0`):

```
-/+ destroy and then create replacement
+/- create replacement and then destroy
  # local_file.release_notes will be replaced due to changes in replace_triggered_by
  # random_password.app must be replaced
  # terraform_data.build must be replaced
      ~ triggers_replace = [
Plan: 4 to add, 0 to change, 4 to destroy.
```

`replace_triggered_by` can only refer to managed resources (not variables or locals). Wrap a variable in a `terraform_data` resource's `triggers_replace` when you need that.

### `prevent_destroy`

```hcl
resource "terraform_data" "db" {
  input = "x"
  lifecycle {
    prevent_destroy = true # since 1.12: may be var.protect_db
  }
}
```

Real output of `tofu destroy`:

```
Error: Resource instance cannot be destroyed

  on main.tf line 1:
   1: resource "terraform_data" "db" {

Resource instance terraform_data.db has prevent_destroy set, but the plan
calls for it to be destroyed.

To proceed, either disable prevent_destroy for this resource or exclude
instances of this resource from this round using:
    -exclude="terraform_data.db"
```

`prevent_destroy` only protects while the block is in the configuration; deleting the whole resource block removes the protection too.

### `ignore_changes`

Use it when something outside OpenTofu legitimately changes an argument (an autoscaler changing a size, a tag added by a policy). `ignore_changes = all` ignores every argument after creation. Do not use it to hide drift you should fix.

### `enabled` (1.11+)

```hcl
resource "terraform_data" "opt" {
  input = "y"
  lifecycle {
    enabled = var.enabled
  }
}

output "opt_id" {
  value = terraform_data.opt == null ? "disabled" : terraform_data.opt.id
}
```

When `enabled` is false the resource is `null` (no `[0]` indexing as with `count`). Real plan for `-var enabled=false`:

```
  # terraform_data.opt will be destroyed
  # (because enabled is false)
  - resource "terraform_data" "opt" {
...
Plan: 0 to add, 0 to change, 1 to destroy.

Changes to Outputs:
  ~ opt_id = "3eef8f23-f313-0c63-59f7-68a155c62565" -> "disabled"
```

`enabled` cannot be combined with `count` (real error: `Invalid combination of "count" and "enabled"` — "mutually-exclusive") or with `for_each`.

### `destroy = false` (1.12+)

Hand a resource over to another team or tool without deleting it:

```hcl
resource "terraform_data" "a" {
  input = "x"
  lifecycle {
    destroy = false
  }
}
```

Real output of `tofu destroy`:

```
  . forget
OpenTofu will perform the following actions:
  # terraform_data.a will be removed from the OpenTofu state but will not be destroyed
 (because lifecycle.destroy = false is set in the configuration)
```

For forgetting a resource whose block you delete, the `removed` block does the same; see [Module 05 — `removed`](../05-state-management/05-state-management.md).

[↑ Back to TOC](#table-of-contents)

---

## Custom Conditions (Preview)

Conditions turn assumptions into checked rules. This is a short introduction; [Module 12](../12-advanced-patterns/12-advanced-patterns.md) goes deeper.

| Construct | Where | Checked | On failure |
|---|---|---|---|
| `validation` | `variable` | when the value is known | error ([Module 04](../04-variables-and-outputs/04-variables-and-outputs.md)) |
| `precondition` | `lifecycle` of a resource/data source, or an `output` | before the object is planned/applied | error, nothing is changed |
| `postcondition` | `lifecycle` of a resource/data source | after it is planned/applied (`self` refers to it) | error |
| `check` block | top level | at the end of every plan and apply | **warning** only |

```hcl
variable "port" {
  type    = number
  default = 80
}

resource "terraform_data" "svc" {
  input = var.port
  lifecycle {
    precondition {
      condition     = var.port >= 1024
      error_message = "Use an unprivileged port (>= 1024), got ${var.port}."
    }
  }
}

check "port_file" {
  assert {
    condition     = fileexists("${path.module}/port.txt")
    error_message = "port.txt has not been written yet."
  }
}
```

Real output of `tofu plan`:

```
Warning: Check block assertion failed
  on main.tf line 16, in check "port_file":
  16:     condition     = fileexists("${path.module}/port.txt")
    ├────────────────
    │ path.module is "."
port.txt has not been written yet.

Error: Resource precondition failed
  on main.tf line 9, in resource "terraform_data" "svc":
   9:       condition     = var.port >= 1024
    ├────────────────
    │ var.port is 80
Use an unprivileged port (>= 1024), got 80.
```

With `-var port=8080` the plan succeeds (`Plan: 1 to add`) and the check is still only a warning.

[↑ Back to TOC](#table-of-contents)

---

## Data Sources

Data sources are **read-only** queries. They read existing infrastructure or external data without creating or managing it.

```hcl
data "local_file" "index_readback" {
  filename = local_file.index.filename
}

output "index_line_count" {
  value = length(split("\n", data.local_file.index_readback.content))
}
```

### When Is a Data Source Read?

- **During plan**, if all its arguments are known and it does not depend on a resource with pending changes. The result is saved in state (under `"mode": "data"`) but is re-read on every plan.
- **During apply**, if an argument is unknown, or it depends (by reference or `depends_on`) on a managed resource that has changes in this plan. Its attributes are then `(known after apply)` in the plan.

The example reads a file the same configuration creates. Because `filename` refers to `local_file.index`, OpenTofu postpones the read automatically — no `depends_on` needed. Real plan output:

```
  # data.local_file.index_readback will be read during apply
  # (depends on a resource or a module with changes pending)
 <= data "local_file" "index_readback" {
      + content              = (known after apply)
      + content_base64       = (known after apply)
```

Note the difference between **unknown** and **null**: an unknown value is "not decided yet, will be known after apply"; `null` means "no value". A deferred data source is unknown during plan, not null.

> **Avoid `depends_on` on data sources** unless you need it: it forces the read to apply time whenever the dependency has any change, which makes every downstream value unknown and plans noisier.

[↑ Back to TOC](#table-of-contents)

---

## Provider-Defined Functions

Since OpenTofu 1.7, providers can ship functions, called as `provider::<local name>::<function>(...)`. The provider must be listed in `required_providers`.

From the example's `data.tf`:

```hcl
locals {
  # From hashicorp/local 2.5+.
  templates_dir_exists = provider::local::direxists("${path.module}/templates")

  # Built-in provider functions under provider::terraform:: (OpenTofu 1.10+).
  team_defaults = provider::terraform::decode_tfvars(<<-EOT
    owner = "platform-team"
    tier  = "standard"
  EOT
  )
}
```

| Function | Provider | Does |
|---|---|---|
| `provider::local::direxists(path)` | `hashicorp/local` | `true` if the directory exists |
| `provider::terraform::decode_tfvars(str)` | built-in (1.10+) | parse `.tfvars` syntax into an object |
| `provider::terraform::encode_tfvars(obj)` | built-in (1.10+) | render an object as `.tfvars` text |
| `provider::terraform::encode_expr(value)` | built-in (1.10+) | render any value as an HCL expression |

> Functions run during plan, so a function that inspects the filesystem sees the state **before** apply. Checking a directory that this configuration creates would flip from `false` to `true` after the first apply and cause a permanent diff; the example checks its own `templates` directory instead.

[↑ Back to TOC](#table-of-contents)

---

## Internals: The Resource Lifecycle over gRPC

Knowing which provider calls OpenTofu makes helps you read plans and debug providers (`TF_LOG=trace` shows them).

```mermaid
sequenceDiagram
    participant Core as OpenTofu core
    participant P as Provider
    Core->>P: GetProviderSchema
    Core->>P: ValidateResourceConfig
    Core->>P: ReadResource (refresh each object in state)
    Core->>P: ReadDataSource (if it can be read now)
    Core->>P: PlanResourceChange (prior state + config → planned state)
    P-->>Core: planned state, RequiresReplace paths
    Note over Core: plan shown and approved
    Core->>P: ApplyResourceChange (create / update / delete)
    P-->>Core: new state
```

| Situation | Calls | Plan symbol |
|---|---|---|
| In config, not in state | `PlanResourceChange` + `ApplyResourceChange` (prior state null) | `+` |
| In both, arguments differ | same, with prior and planned state | `~` |
| Argument the provider can't update | provider returns `RequiresReplace` | `-/+` (or `+/-` with `create_before_destroy`) |
| In state, not in config | `ApplyResourceChange` with planned state null | `-` |
| `import` block / `tofu import` | `ImportResourceState` + `ReadResource` | `# ... will be imported` |

Unknown values appear as `(known after apply)`. They cannot be used as `count` or as `for_each` keys, because OpenTofu must know how many instances exist before it can plan them.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/).

### Exercise 1 — Easy: Create Local Files

In a new directory, create a configuration that:

1. Declares the `local` provider in `required_providers` with a version constraint
2. Creates `output/hello.txt` with the content `Hello, OpenTofu!`
3. Creates `output/info.txt` with the content `Generated by OpenTofu <tofu version>` — use a variable, not `timestamp()` (why?)
4. Sets `file_permission = "0644"` on both
5. Outputs the absolute paths of both files

Run `tofu init && tofu apply`, then `tofu plan` again: it must report no changes.

### Exercise 2 — Medium: for_each with random_pet

Create a configuration that:

1. Defines a `map(string)` variable `environments` with keys `dev`, `staging`, `prod` and a description for each
2. Creates one `random_pet` per environment (`for_each`) and one `local_file` per environment at `output/<env>-config.txt` containing the name, description and pet name
3. Outputs a map of environment → file path and a map of environment → pet name
4. Removes `staging` from the variable and shows that the plan destroys only the staging file and pet (with `count` the `prod` instances would be replaced too)

### Exercise 3 — Hard: terraform_data Trigger Chain

Create a configuration that:

1. Has a `local_file` that writes a "config" file (content controlled by a variable)
2. Has a `terraform_data` "processor" with `triggers_replace = [local_file.config.content]` and a `local-exec` provisioner that appends a line to `output/process.log`
3. Has a second `terraform_data` "notifier" with `lifecycle { replace_triggered_by = [terraform_data.processor] }` and a `local-exec` that writes `output/notified.txt`
4. Runs `tofu apply` twice without changes — only the first apply runs the provisioners
5. Changes the config variable and applies — only the processor and notifier re-run
6. Explains in comments why `triggers_replace = [timestamp()]` makes a resource replace on every apply, and when that is and is not desirable

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. You use `cloudflare_record` without a `required_providers` entry. What happens at `tofu init`?
   <details><summary>Answer</summary>OpenTofu infers <code>hashicorp/cloudflare</code>, which is the wrong namespace (the provider is <code>cloudflare/cloudflare</code>), so init fails. Always declare <code>source</code> and a version constraint.</details>

2. What replaces `null_resource`, and why is it better?
   <details><summary>Answer</summary><code>terraform_data</code>. It is built into OpenTofu (no provider download), <code>triggers_replace</code> takes any value type, and it can hold a value via <code>input</code>/<code>output</code>. Existing <code>null_resource</code>s can be migrated with a <code>moved</code> block.</details>

3. A `local-exec` provisioner fails during create. What state is the resource in, and what happens next apply?
   <details><summary>Answer</summary>The resource is saved in state as <strong>tainted</strong>; the next plan replaces it ("is tainted, so it must be replaced"). With <code>on_failure = continue</code> the error is ignored instead.</details>

4. Why can't `for_each` use a list, a sensitive map, or keys computed by another resource?
   <details><summary>Answer</summary><code>for_each</code> needs string keys that become resource addresses: a list has no keys (use <code>toset()</code>), sensitive values would be exposed in addresses, and the keys must be known at plan time to know which instances exist.</details>

5. What is the difference between `lifecycle { enabled = false }` and `lifecycle { destroy = false }`?
   <details><summary>Answer</summary><code>enabled = false</code> (1.11) means the resource should not exist: an existing object is destroyed and the resource evaluates to <code>null</code>. <code>destroy = false</code> (1.12) means "when this resource is removed or destroyed, only forget it from state and leave the real object in place".</details>

6. Your plan says a data source "will be read during apply". Why, and what does that mean for values derived from it?
   <details><summary>Answer</summary>It refers to a resource with pending changes (or has an unknown argument, or a <code>depends_on</code> on a changing resource). Its attributes, and everything derived from them, are <code>(known after apply)</code> in the plan.</details>

7. How does `create_before_destroy` change the plan symbol for a replacement?
   <details><summary>Answer</summary>From <code>-/+</code> (destroy, then create) to <code>+/-</code> (create the replacement, then destroy the old object).</details>

8. A `check` block assertion fails. Does the apply stop?
   <details><summary>Answer</summary>No. <code>check</code> assertions produce warnings only. Use a <code>precondition</code>/<code>postcondition</code> or variable <code>validation</code> to stop a run.</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu Providers](https://opentofu.org/docs/language/providers/) — configuration, aliases, provider `for_each`
- [OpenTofu Registry search](https://search.opentofu.org/) — find providers and modules and their docs
- [hashicorp/local](https://search.opentofu.org/provider/hashicorp/local/latest) — `local_file`, `local_sensitive_file`, functions
- [hashicorp/random](https://search.opentofu.org/provider/hashicorp/random/latest) — all random resources
- [The terraform_data resource](https://opentofu.org/docs/language/resources/terraform-data/)
- [Resource meta-arguments](https://opentofu.org/docs/language/meta-arguments/) — `count`, `for_each`, `depends_on`, `provider`, `lifecycle`
- [Custom conditions](https://opentofu.org/docs/language/expressions/custom-conditions/) — validation, pre/postconditions, check blocks
- [Provisioners](https://opentofu.org/docs/language/resources/provisioners/syntax/) — and why they are a last resort
- [Data sources](https://opentofu.org/docs/language/data-sources/)

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| Provider | A plugin process that OpenTofu drives over gRPC |
| `required_providers` | Always declare `source` and a version constraint |
| Aliases / provider `for_each` | Several configurations of one provider; `for_each` instances must outlive their resources (1.9+) |
| `terraform_data` | Built-in replacement for `null_resource`: triggers, values, provisioners |
| Provisioners | Last resort; failures taint the resource; WinRM is deprecated/removed, use SSH |
| `local_file` | Set `file_permission`; paths are relative, use `abspath()` |
| `random_*` | Generated once; `keepers` control regeneration; `random_password` for secrets |
| `count` / `for_each` | Numbered vs keyed instances; `for_each` keys must be known and non-sensitive |
| `lifecycle` | `create_before_destroy`, `prevent_destroy`, `ignore_changes`, `replace_triggered_by`, `enabled` (1.11), `destroy = false` (1.12) |
| Conditions | `precondition`/`postcondition` fail the run; `check` only warns |
| Data sources | Read during plan when possible, otherwise during apply |
| Provider functions | `provider::<name>::<fn>()`, evaluated during plan |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 04 — Variables & Outputs](../04-variables-and-outputs/04-variables-and-outputs.md)**

Master every variable type, validation rules, sensitive and ephemeral values, locals, and complex variable patterns.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
