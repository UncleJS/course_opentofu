# Module 06 — Modules

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-06-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Intermediate-yellow)](.)
[![Time](https://img.shields.io/badge/Time-120%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [Module Concepts](#module-concepts)
  - [Root Module vs Child Modules](#root-module-vs-child-modules)
  - [What a Module Is](#what-a-module-is)
  - [When to Use Modules](#when-to-use-modules)
- [Module Sources](#module-sources)
  - [Local Paths](#local-paths)
  - [Registry Sources](#registry-sources)
  - [Git, GitHub and Bitbucket](#git-github-and-bitbucket)
  - [Archives over HTTP, S3 and GCS](#archives-over-http-s3-and-gcs)
  - [Mercurial](#mercurial)
  - [OCI Registries (OpenTofu 1.10+)](#oci-registries-opentofu-110)
  - [Choosing a Source](#choosing-a-source)
- [Dynamic Sources and Early Evaluation](#dynamic-sources-and-early-evaluation)
- [Module Inputs and Outputs](#module-inputs-and-outputs)
  - [Passing Inputs to a Module](#passing-inputs-to-a-module)
  - [Accessing Module Outputs](#accessing-module-outputs)
  - [Module Output Passthrough](#module-output-passthrough)
- [Deprecating Inputs and Outputs](#deprecating-inputs-and-outputs)
- [Module Versioning and Installation](#module-versioning-and-installation)
  - [`version` Argument (Registry Modules Only)](#version-argument-registry-modules-only)
  - [Where Module Versions Are Recorded](#where-module-versions-are-recorded)
  - [Installing and Upgrading](#installing-and-upgrading)
  - [Safe Upgrade Process](#safe-upgrade-process)
- [Module Composition Patterns](#module-composition-patterns)
  - [Flat Module Structure (Recommended for Most Cases)](#flat-module-structure-recommended-for-most-cases)
  - [Nested Module Structure](#nested-module-structure)
  - [Wrapper Module Pattern](#wrapper-module-pattern)
  - [Library Module vs App Module](#library-module-vs-app-module)
- [`for_each` and `count` on Modules](#for_each-and-count-on-modules)
  - [`for_each`](#for_each)
  - [`count` for Optional Modules](#count-for-optional-modules)
  - [Rules for `for_each` and `count` Values](#rules-for-for_each-and-count-values)
- [Passing Providers to Modules](#passing-providers-to-modules)
  - [Default Inheritance](#default-inheritance)
  - [Passing an Aliased Provider](#passing-an-aliased-provider)
  - [Provider `for_each` (OpenTofu 1.9+)](#provider-for_each-opentofu-19)
- [Refactoring Into Modules with `moved`](#refactoring-into-modules-with-moved)
- [Module Development Best Practices](#module-development-best-practices)
  - [Standard File Layout](#standard-file-layout)
  - [Always Declare `required_providers` and the OpenTofu Version](#always-declare-required_providers-and-the-opentofu-version)
  - [Add Input Validation](#add-input-validation)
  - [Don't Configure Providers in Child Modules](#dont-configure-providers-in-child-modules)
  - [Use `.tofu` Files for OpenTofu-Only Features](#use-tofu-files-for-opentofu-only-features)
  - [Test Your Modules](#test-your-modules)
- [Publishing Modules](#publishing-modules)
  - [Semantic Versioning](#semantic-versioning)
  - [Declare Which OpenTofu (and Terraform) Versions You Support](#declare-which-opentofu-and-terraform-versions-you-support)
  - [Public OpenTofu Registry](#public-opentofu-registry)
  - [Private Distribution](#private-distribution)
- [Internals: The Module Graph](#internals-the-module-graph)
  - [Module Instance Expansion](#module-instance-expansion)
  - [Module Paths](#module-paths)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Extract to a Child Module](#exercise-1--easy-extract-to-a-child-module)
  - [Exercise 2 — Medium: `for_each` Module Instantiation](#exercise-2--medium-for_each-module-instantiation)
  - [Exercise 3 — Hard: Two-Layer Module Composition](#exercise-3--hard-two-layer-module-composition)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Modules are the main tool for reuse, encapsulation and organisation in OpenTofu. A well-designed module hides implementation detail behind a small, typed interface, so your infrastructure becomes as composable as a library of functions.

The runnable example for this module is in [`examples/`](examples/). It calls the [`file-generator`](examples/file-generator/) child module once per environment with `for_each`, and once more with `count` for an optional README. Module 11 reuses the same `file-generator` module for its tests.

```bash
cd modules/06-modules/examples
tofu init
tofu apply
tofu state list
```

### Learning objectives

By the end of this module you can:

- Explain the difference between root and child modules, and design a module interface with typed, validated variables and outputs
- Choose a module source (local, registry, Git, HTTP/S3/GCS archive, OCI) and pin it correctly
- Explain where module versions are recorded (`.terraform/modules/modules.json`, not the lock file)
- Use `for_each`, `count` and `one()` with modules, and pass providers (including `for_each` provider instances) into them
- Use early-evaluated variables in `source`/`version`, mark inputs/outputs as `deprecated`, and use `.tofu` files for OpenTofu-only code
- Refactor resources into a module with `moved` blocks, and publish a module with semantic version tags

### Prerequisites

- Modules 01–05 completed (variables, outputs, state)
- OpenTofu 1.13 or later (`tofu version`), or the course container `ghcr.io/opentofu/opentofu:1.13.12`

[↑ Back to TOC](#table-of-contents)

---

## Module Concepts

### Root Module vs Child Modules

Every OpenTofu configuration has a **root module**: the directory where you run `tofu init`, `plan` and `apply`. A root module can call **child modules**, which are reusable units of configuration. Child modules can call further child modules.

```mermaid
flowchart TD
  root["Root module<br/>(where you run tofu apply)"]
  root -->|"module &quot;app_files&quot;<br/>source = ./file-generator"| a["file-generator<br/>instance 1"]
  root -->|"module &quot;reports&quot;<br/>source = ./file-generator"| b["file-generator<br/>instance 2"]
  a --> ra["local_file.files[...]"]
  b --> rb["local_file.files[...]"]
```

### What a Module Is

A module is simply **a directory of `.tf` (and/or `.tofu`) files**. Nothing in the directory marks it as a module. What makes it a child module is that another module calls it with a `module` block.

### When to Use Modules

Use modules when:
- The same pattern of resources is repeated across environments or projects
- You want to enforce consistent configuration (standard tagging, naming, permissions)
- A group of resources forms a logical unit with a clear interface
- You want to hide complexity behind a simple API

**When NOT to use modules:**
- Single-use configurations that won't be repeated
- When the abstraction adds more complexity than it removes
- To satisfy a DRY reflex when the duplication is minor
- A "module" that only wraps a single resource and passes every argument through

> A good rule of thumb: if you find yourself copy-pasting 5+ resources across multiple directories, it is time to create a module.

[↑ Back to TOC](#table-of-contents)

---

## Module Sources

The `source` argument tells OpenTofu where to find the module code. `tofu init` (or `tofu get`) downloads remote sources into `.terraform/modules/`.

### Local Paths

```hcl
module "files" {
  source = "./file-generator"            # relative to the calling module
}

module "shared" {
  source = "../shared-modules/logger"    # relative, going up
}
```

Local paths must start with `./` or `../`. They are read **in place**, not copied: OpenTofu records the path in `.terraform/modules/modules.json` and loads the files directly. Edits to a local module's code are picked up by the next `plan` without running `init` again. You only need `tofu init` when you **add** a new `module` block, change a `source`, or the module needs a new provider.

### Registry Sources

```hcl
# Public registry (registry.opentofu.org by default)
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"
}

# Private registry: hostname prefix
module "internal" {
  source  = "registry.example.com/platform/k8s-cluster/azurerm"
  version = "2.1.0"
}
```

Registry addresses have the form `<NAMESPACE>/<NAME>/<PROVIDER>`, with an optional `<HOSTNAME>/` prefix. Only registry sources support the `version` argument.

### Git, GitHub and Bitbucket

```hcl
# HTTPS, tag ref
module "files" {
  source = "git::https://github.com/myorg/tofu-modules.git//file-generator?ref=v1.2.0"
}

# SSH, branch ref
module "files" {
  source = "git::ssh://git@github.com/myorg/tofu-modules.git//file-generator?ref=main"
}

# Shallow clone: depth needs ref to be a branch or tag (not a commit ID)
module "files" {
  source = "git::https://github.com/myorg/tofu-modules.git//file-generator?depth=1&ref=v1.2.0"
}

# A specific commit (most reproducible)
module "files" {
  source = "git::https://github.com/myorg/tofu-modules.git//file-generator?ref=51d462976d84fdea54b47d80dcabbf680badcdb8"
}

# GitHub / Bitbucket shorthands
module "files" {
  source = "github.com/myorg/tofu-modules//file-generator?ref=v1.2.0"
}
```

The `//` separates the repository (or archive) from a **subdirectory** inside it. It must come before any `?` query arguments.

### Archives over HTTP, S3 and GCS

```hcl
# Plain HTTPS archive (.zip, .tar.gz, ...)
module "vpc" {
  source = "https://example.com/vpc-module.zip"
}

# Subdirectory inside an archive
module "vpc" {
  source = "https://example.com/network-modules.zip//vpc"
}

# S3 bucket object (uses the usual AWS credential chain)
module "vpc" {
  source = "s3::https://s3-eu-west-1.amazonaws.com/examplecorp-tofu-modules/vpc.zip"
}

# Google Cloud Storage object
module "vpc" {
  source = "gcs::https://www.googleapis.com/storage/v1/modules/foomodule.zip"
}
```

### Mercurial

```hcl
module "vpc" {
  source = "hg::http://example.com/vpc.hg?ref=v1.2.0"
}
```

### OCI Registries (OpenTofu 1.10+)

OpenTofu can install module packages from any OCI Distribution registry (GHCR, Harbor, Zot, a cloud container registry ...):

```hcl
module "vpc" {
  source = "oci://ghcr.io/myorg/tofu-modules/vpc?tag=v1.2.0"
}
```

- `?tag=` selects a tag. Without `tag` or `digest`, OpenTofu uses the tag `latest`.
- `?digest=sha256:...` pins an exact manifest digest, which is the most reproducible choice.
- `version` is not supported: tags and digests do that job.

Publishing an OCI module package is covered in [Publishing Modules](#publishing-modules).

### Choosing a Source

| Source | Version pinning | Good for |
|---|---|---|
| Local path | None (it is your code) | Modules that live in the same repo |
| Registry | `version` constraint | Shared public or internal modules |
| Git | `?ref=` tag or commit | Private modules without a registry |
| HTTP/S3/GCS archive | Change the URL/object | Air-gapped or artifact-store distribution |
| OCI | `?tag=` / `?digest=` | Reusing existing container registries and their access control |

[↑ Back to TOC](#table-of-contents)

---

## Dynamic Sources and Early Evaluation

Since **OpenTofu 1.8**, `source` and `version` may use **variables and locals**, as long as their values are known during `tofu init`. OpenTofu calls this *early evaluation*. The values cannot come from resources, data sources or provider-defined functions, because there is no state at init time.

```hcl
variable "modules_ref" {
  type    = string
  default = "v1.2.0"
}

locals {
  modules_repo = "git::https://github.com/myorg/tofu-modules.git"
}

module "files" {
  source = "${local.modules_repo}//file-generator?ref=${var.modules_ref}"
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = var.vpc_module_version
}
```

Because `init` needs the values, pass variables to `init` as well as to `plan`/`apply`:

```bash
tofu init  -var modules_ref=v1.3.0
tofu plan  -var modules_ref=v1.3.0
```

If a required variable is missing at init time, `tofu init` stops with an error like this (real output):

```
  on main.tf line 13, in module "g":
  13:   source   = "./mods/${var.mod_dir}"

module.g.source depends on var.mod_dir which is not available
```

Use this sparingly. A source that changes per environment makes plans harder to review. Typical uses are a monorepo-wide `ref` and a central module-version variable.

[↑ Back to TOC](#table-of-contents)

---

## Module Inputs and Outputs

A module's variables and outputs are its public API. The example module, [`file-generator`](examples/file-generator/), has this interface:

| Input | Type | Default |
|---|---|---|
| `output_dir` | `string` | required (validated non-empty) |
| `files` | `map(string)` | required (at least one) |
| `file_prefix` | `string` | `""` |
| `file_permission` | `string` | `"0644"` (validated octal) |
| `environment` | `string` | `"default"` |

| Output | Value |
|---|---|
| `file_paths` | map of file key => path of the created file |
| `file_count` | number of files created |

### Passing Inputs to a Module

```hcl
module "app_files" {
  source = "./file-generator"

  # These become var.* inside the module
  output_dir  = "${path.root}/output/app"
  file_prefix = "app"
  files = {
    config = "app configuration content"
    readme = "app readme content"
  }
}
```

### Accessing Module Outputs

Module outputs are read as `module.<NAME>.<OUTPUT>`:

```hcl
output "app_config_path" {
  value = module.app_files.file_paths["config"]
}

# Use a module output as input to another resource
resource "local_file" "index" {
  filename = "${path.root}/output/index.txt"
  content  = join("\n", values(module.app_files.file_paths))
}
```

Only declared outputs are visible to the caller. Resources inside a module (`local_file.files`) are private: you cannot reference `module.app_files.local_file.files` from the root.

### Module Output Passthrough

A common pattern is for the root module to expose child outputs directly:

```hcl
output "all_paths" {
  description = "All file paths from the file generator module"
  value       = module.app_files.file_paths
}
```

[↑ Back to TOC](#table-of-contents)

---

## Deprecating Inputs and Outputs

Since **OpenTofu 1.10**, a module author can mark a variable or output as `deprecated`. Callers keep working but get a warning, which gives them time to migrate before the next major version removes it.

```hcl
# Inside the child module
variable "old_name" {
  type       = string
  default    = null
  deprecated = "Use name instead."
}

output "legacy_path" {
  value      = local_file.f.filename
  deprecated = "Use path instead."
}
```

Real warnings from a caller that still uses both:

```
Warning: Variable marked as deprecated by the module author

  on main.tf line 19, in module "g":
  19:   old_name = "x"

Variable "old_name" is marked as deprecated with the following message:
Use name instead.

Warning: Value derived from a deprecated source

  on main.tf line 25, in output "legacy":
  25: output "legacy" { value = module.g["dev"].legacy_path }

This value is derived from module.g["dev"].legacy_path, which is deprecated
with the following message:
Use path instead.
```

[↑ Back to TOC](#table-of-contents)

---

## Module Versioning and Installation

### `version` Argument (Registry Modules Only)

```hcl
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"   # any 5.x release, >= 5.0
}
```

For Git sources use `?ref=<tag or commit>`; for OCI use `?tag=` or `?digest=`.

### Where Module Versions Are Recorded

The dependency lock file, `.terraform.lock.hcl`, records **providers only**. It does **not** record module versions or checksums.

Module installs are recorded in `.terraform/modules/modules.json`, which is a local cache and is not committed. Real content after `tofu init` for a root module with two local module calls (`g` and `opt`):

```json
{"Modules":[{"Key":"","Source":"","Dir":"."},{"Key":"g","Source":"./mods/greeter","Dir":"mods/greeter"},{"Key":"opt","Source":"./mods/greeter2","Dir":"mods/greeter2"}]}
```

Consequences:

- A `version = "~> 5.0"` constraint can resolve to a **different** 5.x release on a fresh checkout or CI runner.
- For reproducible builds, pin an exact version (`version = "5.8.1"`), a Git tag or commit (`?ref=v1.2.0`), or an OCI digest.
- Review module upgrades as code changes: bump the pin in a pull request.

### Installing and Upgrading

```bash
tofu init              # install providers + modules (only missing modules are downloaded)
tofu get               # install/refresh modules only
tofu init -upgrade     # re-resolve modules and providers to the newest allowed versions
tofu get -update       # same, for modules only
```

### Safe Upgrade Process

1. On a branch, change the pinned version (or run `tofu init -upgrade` for a range constraint)
2. Read the module's changelog for breaking changes, removed inputs and `moved` blocks
3. Run `tofu plan`. Look for unexpected replacements and deprecation warnings
4. Apply to a non-production environment first (see [Module 07](../07-workspaces/07-workspaces.md))
5. Merge, then promote the same change to production

[↑ Back to TOC](#table-of-contents)

---

## Module Composition Patterns

### Flat Module Structure (Recommended for Most Cases)

All module calls are at the root level. Simple and easy to trace:

```
root/
├── main.tf          # calls multiple modules directly
└── modules/
    ├── files/
    └── reports/
```

```hcl
module "app_files" {
  source = "./modules/files"
  # ...
}

module "report_files" {
  source = "./modules/reports"
  # ...
}
```

### Nested Module Structure

A module calls other modules internally. Useful for higher-level abstractions, but harder to trace. Keep nesting to two levels where you can.

```mermaid
flowchart LR
  root["root module"] --> env["modules/environment"]
  env --> fs["modules/file-set"]
  env --> m["local_file.manifest"]
  fs --> f["local_file.this[...]"]
```

[Exercise 3](#exercise-3--hard-two-layer-module-composition) builds exactly this structure.

### Wrapper Module Pattern

A thin wrapper around an existing module that enforces organisational standards:

```hcl
# modules/standard-files/main.tf
# Wraps file-generator and enforces naming conventions
module "file_gen" {
  source = "../file-generator"

  file_prefix = "org-${var.team}-${var.environment}"
  environment = var.environment
  output_dir  = var.output_dir
  files       = var.files
}

# Mandatory metadata file next to the generated files
resource "local_file" "metadata" {
  filename = "${var.output_dir}/.metadata"
  content = jsonencode({
    team        = var.team
    environment = var.environment
    managed_by  = "opentofu"
  })
}
```

### Library Module vs App Module

| Type | Purpose | Characteristics |
|---|---|---|
| **Library module** | Reusable across many projects | Highly parameterised, no assumptions about context |
| **App module** | Specific to one application | Can have opinionated defaults, less general |

[↑ Back to TOC](#table-of-contents)

---

## `for_each` and `count` on Modules

### `for_each`

You can create several instances of a module with `for_each`. This is the core of [`examples/main.tf`](examples/main.tf):

```hcl
variable "environments" {
  type = map(object({
    files = map(string)
  }))
  # default: dev, staging and prod, each with config + notes files
}

module "env_files" {
  source   = "./file-generator"
  for_each = var.environments

  output_dir  = "${path.root}/output/${each.key}"
  files       = each.value.files
  environment = each.key
  file_prefix = each.key
}

output "all_paths" {
  value = { for env, mod in module.env_files : env => mod.file_paths }
}

output "total_files" {
  value = sum([for mod in module.env_files : mod.file_count])
}
```

Real output of `tofu apply` and `tofu state list`:

```
all_paths = {
  "dev" = {
    "config" = "./output/dev/dev-config.txt"
    "notes" = "./output/dev/dev-notes.txt"
  }
  "prod" = { ... }
  "staging" = { ... }
}
total_files = 6

module.env_files["dev"].local_file.files["config"]
module.env_files["dev"].local_file.files["notes"]
module.env_files["prod"].local_file.files["config"]
...
```

Module instance addresses look like `module.env_files["dev"]`. When you remove a key from the map, only that instance's resources are destroyed; the others are unaffected. This is why `for_each` is almost always preferred over `count` for multiple module instances.

### `count` for Optional Modules

`count = condition ? 1 : 0` is the idiom for a module that may or may not exist. Read its outputs with a splat plus `one()`, which returns the single element or `null` for an empty list:

```hcl
module "readme" {
  source = "./file-generator"
  count  = var.create_readme ? 1 : 0

  output_dir = "${path.root}/output"
  files      = { README = "Generated by the module 06 example." }
}

output "readme_path" {
  value = one(module.readme[*].file_paths["README"])
}
```

Real result of `tofu plan -var create_readme=false` after an apply:

```
  # module.readme[0].local_file.files["README"] will be destroyed
Plan: 0 to add, 0 to change, 1 to destroy.
  - readme_path = "./output/README.txt" -> null
```

### Rules for `for_each` and `count` Values

- Keys must be known at plan time. A map whose keys depend on a resource attribute that is only known after apply gives `Invalid for_each argument`. Values (not keys) may be unknown.
- A `module` block cannot use both `count` and `for_each`.
- `depends_on` on a module is allowed, but it makes every resource in the module wait for the dependency. Prefer passing an output as an input, which creates precise dependencies.

[↑ Back to TOC](#table-of-contents)

---

## Passing Providers to Modules

### Default Inheritance

A child module with no `providers` argument uses the caller's **default** (un-aliased) provider configurations. No provider block is needed in the child.

```hcl
# Root
provider "local" {}

module "files" {
  source = "./file-generator"   # uses the root's default local provider
}
```

### Passing an Aliased Provider

```hcl
provider "local" {
  alias = "alternate"
}

module "files" {
  source = "./file-generator"
  providers = {
    local = local.alternate   # the child's "local" is the root's local.alternate
  }
}
```

If a child module needs **more than one** configuration of the same provider, it declares the extra names with `configuration_aliases`, and the caller must pass all of them:

```hcl
# Child module versions.tf
terraform {
  required_providers {
    local = {
      source                = "hashicorp/local"
      version               = "~> 2.5"
      configuration_aliases = [local.primary, local.backup]
    }
  }
}

# Caller
module "mirror" {
  source = "./mirror"
  providers = {
    local.primary = local.site_a
    local.backup  = local.site_b
  }
}
```

### Provider `for_each` (OpenTofu 1.9+)

An aliased provider block can have several instances with `for_each`, for example one per region or account. A module instance then picks its provider instance by key:

```hcl
variable "regions" {
  type    = set(string)
  default = ["eu-west-1", "us-east-1", "ap-south-1"]
}

variable "enabled_regions" {
  type    = set(string)
  default = ["eu-west-1", "us-east-1"]
}

provider "aws" {
  alias    = "by_region"
  for_each = var.regions
  region   = each.key
}

module "bucket" {
  source   = "./bucket"
  for_each = var.enabled_regions
  providers = {
    aws = aws.by_region[each.key]
  }
}
```

Use a **different** (superset) collection for the provider than for the module. If both use the same expression, OpenTofu warns (real output, abridged):

```
Warning: Provider configuration for_each matches module

This provider configuration uses the same for_each expression as a module,
which means that subsequent removal of elements from this collection would
cause a planning error.

OpenTofu relies on a provider instance to destroy resource instances that are
associated with it, and so the provider instance must outlive all of its
resource instances by at least one plan/apply round.
```

To retire a region: first remove it from `enabled_regions` and apply (its resources are destroyed by a provider that still exists), then remove it from `regions`.

[↑ Back to TOC](#table-of-contents)

---

## Refactoring Into Modules with `moved`

When you move existing resources into a module, their addresses change (`local_file.config` becomes `module.app.local_file.this["config"]`). Without help, OpenTofu would destroy and recreate them. A `moved` block tells it the object only changed address:

```hcl
moved {
  from = local_file.config
  to   = module.app.local_file.this["config"]
}
```

Module authors use `moved` blocks **inside** a module to rename resources between releases without breaking callers. `moved` also works for whole module calls:

```hcl
moved {
  from = module.files
  to   = module.env_files["dev"]
}
```

Basic `moved`, `removed` and `import` are covered in [Module 05](../05-state-management/05-state-management.md); advanced refactoring in [Module 12](../12-advanced-patterns/12-advanced-patterns.md).

[↑ Back to TOC](#table-of-contents)

---

## Module Development Best Practices

### Standard File Layout

```
file-generator/
├── main.tf          # Resources
├── variables.tf     # Input variable declarations
├── outputs.tf       # Output value declarations
├── versions.tf      # language { compatible_with }, required_providers
├── README.md        # Usage documentation (can be generated with terraform-docs)
├── examples/        # Small runnable callers, also useful for tests
└── tests/           # *.tftest.hcl files for `tofu test`
```

### Always Declare `required_providers` and the OpenTofu Version

Even child modules should declare their provider requirements, so `init` installs the right provider and the caller sees conflicts early. The OpenTofu version goes in a top-level `language` block:

```hcl
# file-generator/versions.tf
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
  }
}
```

Library modules should use a **lower bound** (`>= 2.5`) or a broad range rather than a tight pin, so callers can upgrade providers. Root modules pin tighter and commit the lock file.

> **`required_version` in a `.tf` file is ignored since OpenTofu 1.12.** OpenTofu treats it as a *Terraform* constraint, without a warning, so it gives no protection. For a module that is also used with Terraform, ship two files: `versions.tf` with Terraform's `required_version` and `required_providers`, and `versions.tofu` with the `language` block (or `required_version`) plus the same `required_providers`. When both exist, OpenTofu reads only `versions.tofu`. See [Declaring the OpenTofu Version](../02-installation/02-installation.md#declaring-the-opentofu-version) in Module 02.

### Add Input Validation

```hcl
variable "file_permission" {
  type    = string
  default = "0644"

  validation {
    condition     = can(regex("^0[0-7]{3}$", var.file_permission))
    error_message = "file_permission must be a valid 4-digit octal string (e.g. 0644)."
  }
}
```

### Don't Configure Providers in Child Modules

```hcl
# WRONG: provider block in a child module
provider "local" {}
# A module with its own provider block cannot be used with count, for_each
# or depends_on, and removing the module call later is painful.

# RIGHT: no provider block in the child; the caller configures and passes providers.
```

### Use `.tofu` Files for OpenTofu-Only Features

If a module must also work with Terraform, put OpenTofu-only code in a `.tofu` file. When `main.tofu` and `main.tf` both exist, OpenTofu loads `main.tofu` and **ignores** `main.tf`; Terraform ignores `.tofu` files. Real result of a module with both files:

```hcl
# main.tf   → output "which" { value = "tf" }
# main.tofu → output "which" { value = "tofu" }
```

```
which = "tofu"
```

The same rule applies to `.tofutest.hcl` versus `.tftest.hcl` test files.

### Test Your Modules

Put `*.tftest.hcl` files in the module's `tests/` directory and run `tofu test` from the module directory. A test can also call a module by path with `run { module { source = "..." } }`. See [Module 11 — Testing](../11-testing/11-testing.md), which tests `file-generator`.

[↑ Back to TOC](#table-of-contents)

---

## Publishing Modules

### Semantic Versioning

Tag releases as `vMAJOR.MINOR.PATCH` (`v1.4.0`):

- **MAJOR**: breaking interface changes (removed/renamed inputs or outputs, changed types, resources moved without `moved` blocks)
- **MINOR**: new optional inputs, new outputs, new features
- **PATCH**: fixes that don't change the interface

Deprecate first (with `deprecated`), remove in the next major.

### Declare Which OpenTofu (and Terraform) Versions You Support

Callers need to know which tool versions your module works with:

- **OpenTofu-only module:** a `language { compatible_with { opentofu = ">= 1.13.0" } }` block in `versions.tf`.
- **Module shared with Terraform users:** `versions.tf` keeps Terraform's `required_version` (OpenTofu 1.12+ ignores it in `.tf` files), and a `versions.tofu` next to it carries the OpenTofu constraint and repeats `required_providers`, because OpenTofu then reads only `versions.tofu`.

Details: [Declaring the OpenTofu Version](../02-installation/02-installation.md#declaring-the-opentofu-version).

### Public OpenTofu Registry

The public registry at [search.opentofu.org](https://search.opentofu.org) indexes modules from public GitHub repositories:

- Name the repository `terraform-<PROVIDER>-<NAME>` (for example `terraform-local-filegen`). The registry address becomes `<github-user>/<NAME>/<PROVIDER>`.
- Push semantic version tags. Each tag becomes a version.
- Submit the repository through the [opentofu/registry](https://github.com/opentofu/registry) process.

### Private Distribution

| Option | How callers reference it |
|---|---|
| Git repository with tags | `git::https://git.example.com/mods.git//vpc?ref=v1.4.0` |
| Private registry (any implementation of the module registry protocol) | `registry.example.com/team/vpc/aws` + `version` |
| OCI registry (1.10+) | `oci://registry.example.com/mods/vpc?tag=v1.4.0` |
| Archive in an artifact store / S3 / GCS | `s3::https://...` / `https://.../vpc-1.4.0.zip` |

An OCI module package is a zip of the module directory pushed with the `application/vnd.opentofu.modulepkg` artifact type, for example with [ORAS](https://oras.land):

```bash
cd vpc && zip -r ../module-package.zip .
oras push \
  --artifact-type=application/vnd.opentofu.modulepkg \
  registry.example.com/mods/vpc:v1.4.0 \
  ../module-package.zip:archive/zip
```

[↑ Back to TOC](#table-of-contents)

---

## Internals: The Module Graph

### Module Instance Expansion

Module calls appear in the configuration graph once, whatever their `count` or `for_each`. During the plan walk, OpenTofu **expands** each call dynamically: it evaluates the `for_each`/`count` expression when that node is reached, then creates the instances. A module called with `for_each = { dev = ..., prod = ... }` that contains 3 resources ends up as 6 resource instances.

> **Under the hood:** expansion happens *during* the graph walk, not before it. That is why `for_each` can depend on other values in the configuration (variables, locals, data sources, even resource attributes known at plan time). The limit is that the **keys** must be known when planning: if they depend on a value only known after apply, OpenTofu cannot decide how many instances to plan and reports `Invalid for_each argument`. The fix is to use keys from static data (for example the variable map's keys) or to apply in two steps with `-target`.

### Module Paths

Inside a module:

- `path.module` is the directory of the current module (use it for files that ship with the module, such as templates)
- `path.root` is the root module's directory
- `path.cwd` is the working directory where `tofu` runs

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/). Try each exercise before you look.

### Exercise 1 — Easy: Extract to a Child Module

Build a small reusable module and call it:

1. Create a working directory (for example `~/tofu-lab/06-ex1/`) with a child module in `modules/file-set/` containing `main.tf`, `variables.tf`, `outputs.tf` and `versions.tf`
2. The module accepts `output_dir (string)`, `files (map(string))` and `file_permission (string, default "0644")`. Validate the permission and the file keys
3. The module outputs `file_paths (map(string))`, mapping each key to the **absolute** path (hint: `abspath()`)
4. Call the module from a root `main.tf` with two files, then `tofu apply` and `tofu state list`

Solution: [`solutions/ex1`](solutions/ex1/)

---

### Exercise 2 — Medium: `for_each` Module Instantiation

Using the `file-set` module from Exercise 1:

1. Define a `map(object(...))` variable `environments` with dev/staging/prod, each with a `subdir` string and a `files` map
2. Use `for_each` to instantiate `file-set` once per environment, writing to `output/<subdir>/`
3. Output a combined `all_paths` map of `"<env>/<key>"` → absolute path (hint: `merge([ for ... : { ... } ]...)`)
4. Remove `staging` from the map and run `tofu plan`. Confirm that only staging's files are destroyed

Solution: [`solutions/ex2`](solutions/ex2/)

---

### Exercise 3 — Hard: Two-Layer Module Composition

1. **Layer 1** (`file-set`): from Exercise 1
2. **Layer 2** (`modules/environment/`): calls `file-set` and also writes an `environment-manifest.json` listing the files, the environment name and a creation timestamp. The timestamp must not change on every plan (hint: `terraform_data` with `lifecycle { ignore_changes = [input] }`)
3. **Root module**: calls `environment` with `for_each` for dev/staging/prod
4. Root output `environment_manifests`: map of environment name → manifest path
5. Add a `precondition` to the `environment` module's `manifest_path` output that checks the manifest **file name** is lowercase kebab-case ending in `.json`. (Why not `fileexists()`? Think about the first plan, before the file exists.)
6. Run `tofu plan -var 'manifest_filename=Manifest File.JSON'` and read the error

Solution: [`solutions/ex3`](solutions/ex3/)

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. You edit a `.tf` file inside a local module (`source = "./file-generator"`). Do you need to run `tofu init` before `tofu plan`?

<details><summary>Answer</summary>

No. Local modules are read in place, so `plan` sees the change. You need `init` only when you add a module call, change a `source`/`version`, or need a new provider.
</details>

2. Where does OpenTofu record which version of a registry module was installed? Is it in `.terraform.lock.hcl`?

<details><summary>Answer</summary>

In `.terraform/modules/modules.json`, a local cache that is not committed. The lock file records providers only. To get reproducible module versions, pin an exact `version`, a Git `ref` or an OCI digest.
</details>

3. Which source types accept the `version` argument, and how do you pin the others?

<details><summary>Answer</summary>

Only registry sources. Git uses `?ref=<tag|commit>`, OCI uses `?tag=` or `?digest=`, and archives use a versioned URL/object name. Local paths are not versioned.
</details>

4. How do you create an optional module and read one of its outputs safely?

<details><summary>Answer</summary>

`count = var.enabled ? 1 : 0` on the module, and `one(module.x[*].some_output)` to get the value or `null`.
</details>

5. Can `source` use a variable? What is the catch?

<details><summary>Answer</summary>

Yes, since OpenTofu 1.8 (early evaluation), using variables and locals that are known at init time. You must pass the variable to `tofu init` too (`tofu init -var ...`), and it cannot depend on resources, data sources or provider-defined functions.
</details>

6. Why should a provider's `for_each` collection be a superset of the module's `for_each` collection?

<details><summary>Answer</summary>

A provider instance must still exist to destroy the resources that used it. If both use the same collection, removing a key removes the provider and the resources at the same time, which causes a planning error. OpenTofu warns about this.
</details>

7. A library module wants to use an OpenTofu-only feature but still be usable from Terraform. How?

<details><summary>Answer</summary>

Put the OpenTofu-specific code in a `.tofu` file next to the `.tf` file of the same name. OpenTofu prefers `x.tofu` over `x.tf`; Terraform ignores `.tofu` files.
</details>

8. You move three resources from the root into a new module. How do you avoid destroying and recreating them?

<details><summary>Answer</summary>

Add `moved` blocks from the old addresses to the new ones (`from = local_file.config`, `to = module.app.local_file.this["config"]`), then plan. The plan should show moves and no destroy/create.
</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu: Modules](https://opentofu.org/docs/language/modules/): complete module reference
- [OpenTofu: Module Sources](https://opentofu.org/docs/language/modules/sources/): all source types with examples
- [OpenTofu: Module Composition](https://opentofu.org/docs/language/modules/develop/composition/): patterns and anti-patterns
- [OpenTofu: Providers Within Modules](https://opentofu.org/docs/language/modules/develop/providers/): inheritance, `configuration_aliases`
- [OpenTofu: The `providers` Meta-Argument](https://opentofu.org/docs/language/meta-arguments/module-providers/): passing providers to modules
- [OpenTofu: OCI module packages](https://opentofu.org/docs/cli/oci_registries/module-package/): building and pushing module packages
- [OpenTofu Registry search](https://search.opentofu.org): browse public modules and providers
- [terraform-docs](https://terraform-docs.io/): generate a module README from variables and outputs

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| Module | A directory of `.tf`/`.tofu` files with a variable/output interface |
| Sources | Local, registry, Git, HTTP/S3/GCS archives, Mercurial, OCI (1.10+) |
| Pinning | Only registry uses `version`; Git `?ref=`, OCI `?tag=`/`?digest=` |
| Lock file | Records providers only; modules live in `.terraform/modules/modules.json` |
| Early evaluation | Variables/locals in `source`/`version` (1.8+); pass them to `init` |
| `for_each` / `count` | Key-based instances; `count` + `one()` for optional modules |
| Providers | Inherited by default; pass aliases and `for_each` instances explicitly |
| `deprecated` | Warn callers about inputs/outputs that will be removed (1.10+) |
| `.tofu` files | OpenTofu-only code in dual-compatible modules |
| Refactoring | `moved` blocks keep objects when they move into modules |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 07 — Workspaces](../07-workspaces/07-workspaces.md)**

Use workspaces to manage multiple environments from a single configuration. Understand their limitations and the alternatives.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
