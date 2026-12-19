<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 12 — Advanced Patterns

[![Module](https://img.shields.io/badge/module-12%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Advanced-red?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-150%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

> Go past the basics: dynamic blocks, advanced lifecycle control, `check` blocks, cross-type refactoring, bulk import, ephemeral values, provider `for_each`, and how the dependency graph is really walked.

---

## Table of Contents

- [Overview](#overview)
  - [Learning Objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [Running the Examples](#running-the-examples)
- [Dynamic Blocks in Depth](#dynamic-blocks-in-depth)
  - [Anatomy](#anatomy)
  - [Iterating a map](#iterating-a-map)
  - [Conditional single block](#conditional-single-block)
  - [Nested dynamic blocks](#nested-dynamic-blocks)
  - [Set-typed blocks and plan noise](#set-typed-blocks-and-plan-noise)
  - [When not to use `dynamic`](#when-not-to-use-dynamic)
- [Advanced Lifecycle Control](#advanced-lifecycle-control)
  - [`replace_triggered_by`](#replace_triggered_by)
  - [Dynamic `prevent_destroy` (1.12)](#dynamic-prevent_destroy-112)
  - [`destroy = false` (1.12)](#destroy--false-112)
  - [`enabled` (1.11)](#enabled-111)
  - [`create_before_destroy` propagates](#create_before_destroy-propagates)
- [Custom Conditions and `check` Blocks](#custom-conditions-and-check-blocks)
  - [The `fileexists(self.filename)` trap](#the-fileexistsselffilename-trap)
  - [`check` blocks with scoped data sources](#check-blocks-with-scoped-data-sources)
- [Refactoring with `moved` and `removed`](#refactoring-with-moved-and-removed)
  - [Moving between resource types (1.10)](#moving-between-resource-types-110)
  - [`removed` with `lifecycle` and destroy-time provisioners (1.10)](#removed-with-lifecycle-and-destroy-time-provisioners-110)
- [Import at Scale](#import-at-scale)
  - [`import` with `for_each` (1.7)](#import-with-for_each-17)
  - [`-generate-config-out`](#-generate-config-out)
  - [`identity` instead of `id` (1.12)](#identity-instead-of-id-112)
- [Ephemeral Values and Write-Only Attributes](#ephemeral-values-and-write-only-attributes)
- [Provider `for_each`](#provider-for_each)
- [Sensitive Values: What They Do and Do Not Protect](#sensitive-values-what-they-do-and-do-not-protect)
- [Complex Types](#complex-types)
- [DAG Internals and Parallelism](#dag-internals-and-parallelism)
  - [What is in the graph](#what-is-in-the-graph)
  - [The walk](#the-walk)
  - [Cycles](#cycles)
  - [Visualising](#visualising)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Dynamic blocks](#exercise-1--easy-dynamic-blocks)
  - [Exercise 2 — Medium: Refactor without destroying anything](#exercise-2--medium-refactor-without-destroying-anything)
  - [Exercise 3 — Hard: Guard rails](#exercise-3--hard-guard-rails)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Modules 03–05 taught the building blocks: meta-arguments, `count`/`for_each`, `lifecycle` basics, `terraform_data`, and the first steps with `moved`, `import` and `removed`. This module assumes all of that and goes further. Each section shows what OpenTofu actually prints; every snippet marked as runnable was run with OpenTofu v1.13.12.

### Learning Objectives

By the end of this module you will be able to:

- Generate nested blocks with `dynamic`, including custom iterators, map iteration and conditional single blocks, and know when **not** to use them
- Combine `replace_triggered_by`, `create_before_destroy`, dynamic `prevent_destroy`, `destroy = false` and `enabled`, and predict how they interact
- Choose between variable validation, preconditions, postconditions and `check` blocks, and know when each is evaluated
- Refactor across resource types with `moved` (for example `null_resource` → `terraform_data`) and retire resources with `removed`
- Import many objects at once with `import` + `for_each`, and generate configuration with `-generate-config-out`
- Keep secrets out of state with ephemeral variables, ephemeral resources and write-only attributes
- Fan a provider out with provider `for_each` without painting yourself into a corner
- Read and reason about `tofu graph`, `-parallelism` and dependency cycles

### Prerequisites

- [Module 03 — Providers & Resources](../03-providers-and-resources/03-providers-and-resources.md): meta-arguments, provider aliases, `lifecycle` basics, `terraform_data`
- [Module 04 — Variables & Outputs](../04-variables-and-outputs/04-variables-and-outputs.md): types, `optional()`, validation, sensitive values
- [Module 05 — State Management](../05-state-management/05-state-management.md): state, `moved`/`import`/`removed` basics, `-replace`, `-target`/`-exclude`
- [Module 01 — Introduction](../01-introduction/01-introduction.md): the dependency graph at a conceptual level
- OpenTofu **1.13** or later (several features here need 1.9–1.12; the version is noted next to each one)

[↑ Back to TOC](#table-of-contents)

---

## Running the Examples

Everything runs offline with the `local`, `random`, `archive`, `tls` and `null` providers plus the built-in `terraform_data`.

| Directory | What it shows |
|---|---|
| [`examples/`](examples/) | Dynamic blocks, lifecycle, preconditions, a `check` block, provider `for_each`, and the starting point for all three exercises |
| [`examples/import/`](examples/import/) | `import` with `for_each`, a single `import`, and the basis for `-generate-config-out` |
| [`examples/ephemeral/`](examples/ephemeral/) | Ephemeral variables and resources, write-only attributes, `ephemeralasnull()` |
| [`solutions/ex1`](solutions/ex1/) … [`ex3`](solutions/ex3/) | Complete, runnable solutions to the exercises |

```bash
cd modules/12-advanced-patterns/examples
tofu init
tofu plan
tofu apply
tofu destroy
```

Generated files go to `out/<environment>/` under the directory you run from.

[↑ Back to TOC](#table-of-contents)

---

## Dynamic Blocks in Depth

A `dynamic` block generates repeated **nested blocks** inside a resource, data source, provider or provisioner. It cannot generate arguments, and it cannot generate meta-argument blocks such as `lifecycle` or `provisioner`:

```text
Error: Unsupported block type

  on main.tf line 2, in resource "terraform_data" "x":
   2:   dynamic "lifecycle" {

Blocks of type "lifecycle" are not expected here.
```

To use `dynamic`, the resource type must have a repeatable nested block. The example uses `archive_file` from `hashicorp/archive`, which takes any number of `source { filename, content }` blocks and runs without any cloud account.

### Anatomy

```hcl
# examples/main.tf (excerpt)
resource "archive_file" "bundle" {
  type        = "zip"
  output_path = "${local.env_dir}/bundle.zip"

  dynamic "source" {          # label = the nested block type to generate
    for_each = local.sections # any list, set, map or object
    iterator = section        # optional; default name is the label ("source")

    content {                 # the body of each generated block
      filename = "${section.value.name}.json"
      content = jsonencode({
        index   = section.key # list index (0, 1, ...) or map key
        enabled = section.value.enabled
        weight  = section.value.weight
      })
    }
  }
}
```

Rules worth memorising:

- The label (`"source"`) is the **block type** to generate, not a name you choose.
- `iterator` takes a bare identifier, not a string. `iterator = "section"` fails:

  ```text
  Error: Invalid expression

    on main.tf line 11, in resource "archive_file" "b":
    11:     iterator = "f"

  A single static variable reference is required: only attribute access and
  indexing with constant keys. No calculations, function calls, template
  expressions, etc are allowed here.
  ```

- `<iterator>.key` is the list index for lists, the map key for maps, and equal to `.value` for sets. `<iterator>.value` is the element.
- `for_each` must be a collection. If it is unknown during plan, the whole set of generated blocks is shown as `(known after apply)`.

### Iterating a map

With a map, `.key` is the map key. [`solutions/ex1`](solutions/ex1/main.tf) adds one archive entry per enabled service:

```hcl
dynamic "source" {
  for_each = local.active_services # map(object)
  iterator = svc

  content {
    filename = "services/${svc.key}.json" # "api", "web"
    content  = jsonencode({ port = svc.value.port, replicas = svc.value.replicas })
  }
}
```

Filter with a `for` expression (`{ for k, v in var.services : k => v if v.enabled }`) rather than with conditionals inside `content`: a `dynamic` block cannot skip an element.

### Conditional single block

There is no `if` for blocks. Iterate over a one-element list when the condition holds and an empty list when it does not:

```hcl
dynamic "source" {
  for_each = var.include_readme ? [1] : []

  content {
    filename = "README.txt"
    content  = "Bundle for ${var.project_name} (${var.environment})\n"
  }
}
```

Running `tofu plan -var include_readme=false` against an applied bundle:

```text
  # archive_file.bundle must be replaced
        # (2 unchanged attributes hidden)
      - source { # forces replacement
          - filename = "README.txt" -> null
        # (1 unchanged block hidden)
Plan: 1 to add, 0 to change, 1 to destroy.
```

For an optional block that carries data, iterate over the optional object itself: `for_each = var.logging == null ? [] : [var.logging]`, then use `logging.value.*` inside `content`.

### Nested dynamic blocks

Dynamic blocks nest. The inner block can read the outer iterator. This example needs the AWS provider, so it is not part of the offline examples:

```hcl
resource "aws_s3_bucket_lifecycle_configuration" "logs" {
  bucket = aws_s3_bucket.logs.id

  dynamic "rule" {
    for_each = var.lifecycle_rules # map(object({ prefix = string, transitions = list(object(...)) }))

    content {
      id     = rule.key
      status = "Enabled"

      filter {
        prefix = rule.value.prefix
      }

      dynamic "transition" {
        for_each = rule.value.transitions # inner loop reads the outer iterator

        content {
          days          = transition.value.days
          storage_class = transition.value.storage_class
        }
      }
    }
  }
}
```

### Set-typed blocks and plan noise

`archive_file.source` is a **set** of blocks (its schema says `nesting_mode = "set"`). Sets have no order, so the plan prints blocks in hash order, not in your list order, and adding one element shows the whole set as changing. Running `tofu plan -var section_count=4` after an apply with `section_count=1`:

```text
  # archive_file.bundle must be replaced
-/+ resource "archive_file" "bundle" {
      ~ output_size         = 335 -> (known after apply)
        # (2 unchanged attributes hidden)
      + source { # forces replacement
          + filename = "section-2.json"
      + source { # forces replacement
          + filename = "section-4.json"
      + source { # forces replacement
          + filename = "section-3.json"
        # (2 unchanged blocks hidden)
```

You can check a block's nesting mode with `tofu providers schema -json | jq '.provider_schemas[].resource_schemas.archive_file.block.block_types'`.

### When not to use `dynamic`

- **Fixed, small sets of blocks.** Two hand-written blocks are easier to read and review than a loop over a two-element list.
- **To hide a module's interface.** If every block a caller needs is generated from an opaque `any` variable, the module has no real contract. Type the variable (`list(object({...}))`) instead.
- **When a separate resource exists.** Many providers offer both inline blocks and standalone resources (security group rules, IAM policy attachments). Standalone resources with `for_each` give per-item addresses in state and per-item plans; inline dynamic blocks replace or update the parent as a whole.

> **Under the hood:** `dynamic` is expanded while the configuration is decoded against the provider schema, before the provider sees anything. The provider receives exactly the same request as for hand-written blocks.

[↑ Back to TOC](#table-of-contents)

---

## Advanced Lifecycle Control

[Module 03](../03-providers-and-resources/03-providers-and-resources.md) introduces `create_before_destroy`, `prevent_destroy`, `ignore_changes` and `replace_triggered_by`. This section covers the newer arguments and how they interact.

| Argument | Since | Value | Effect |
|---|---|---|---|
| `create_before_destroy` | — | constant bool | Replacement creates the new object first, then destroys the old one |
| `prevent_destroy` | — / dynamic in **1.12** | bool; since 1.12 may reference variables, locals and other symbols in the module | Rejects any plan that destroys the object |
| `ignore_changes` | — | list of attributes, or `all` | Ignores drift and config changes for those attributes |
| `replace_triggered_by` | — / extended in **1.12** | list of resource references | Replaces this resource when a referenced resource is updated or replaced |
| `enabled` | **1.11** | bool (known at plan, not sensitive, not ephemeral, not null) | Zero or one instance without `count` |
| `destroy` | **1.12** | constant bool | `false` = forget the object instead of destroying it |
| `precondition` / `postcondition` | — | blocks | See [Custom Conditions](#custom-conditions-and-check-blocks) |

### `replace_triggered_by`

It accepts **only references to managed resources**, their instances or their attributes, never plain values. To trigger on a variable, route it through `terraform_data`:

```hcl
resource "terraform_data" "config_revision" {
  input = var.config_revision
}

resource "local_file" "dynamic_config" {
  # ...
  lifecycle {
    create_before_destroy = true
    replace_triggered_by  = [terraform_data.config_revision]
  }
}
```

What fires it:

- A reference to a whole resource or instance (`terraform_data.config_revision`) fires when that instance is **updated or replaced**. Before 1.12 only updates counted; since 1.12 a replacement of the referenced resource also fires.
- A reference to an attribute (`terraform_data.config_revision.output`) fires when that attribute's value changes.

`tofu plan -var config_revision=2` on the example:

```text
  # local_file.dynamic_config will be replaced due to changes in replace_triggered_by
+/- resource "local_file" "dynamic_config" {
        # (4 unchanged attributes hidden)
  # terraform_data.config_revision will be updated in-place
  ~ resource "terraform_data" "config_revision" {
Plan: 1 to add, 1 to change, 1 to destroy.
```

Since 1.12 the referenced attributes are also checked during validate and plan, so a typo in an attribute name fails early.

### Dynamic `prevent_destroy` (1.12)

`prevent_destroy` can now depend on inputs, so one module can protect production without blocking tear-down of a dev copy:

```hcl
lifecycle {
  prevent_destroy = var.protect_config # was: constant true/false only
}
```

A replacement is a destroy. If `replace_triggered_by` (or any `# forces replacement` change) wants to replace a protected resource, the plan fails. `tofu plan -var config_revision=2 -var protect_config=true`:

```text
Error: Resource instance cannot be destroyed

  on main.tf line 82:
  82: resource "local_file" "dynamic_config" {

Resource instance local_file.dynamic_config has prevent_destroy set, but the
plan calls for it to be destroyed.

To proceed, either disable prevent_destroy for this resource or exclude
instances of this resource from this round using:
    -exclude="local_file.dynamic_config"
```

`prevent_destroy` only works while the resource block exists. Delete the block and OpenTofu plans a normal destroy. Use `removed { lifecycle { destroy = false } }` when retiring something that must survive.

### `destroy = false` (1.12)

`lifecycle { destroy = false }` on a **managed resource** means "when this object would be destroyed, forget it instead". The value must be a constant. The setting is stored in state, so it still applies after the block is deleted. With `destroy = false`, `prevent_destroy` has no effect.

```hcl
resource "local_file" "kept" {
  filename = "${path.module}/kept.txt"
  content  = "kept"

  lifecycle {
    destroy = false
  }
}
```

`tofu destroy` then forgets the object, leaves the file on disk, and **exits non-zero** so pipelines notice:

```text
Plan: 0 to add, 0 to change, 4 to destroy, 1 to forget.
...
Error: Destroy was successful but left behind forgotten instances

As requested, OpenTofu has not deleted some remote objects that are no longer
managed by this configuration. Those objects continue to exist in their
remote system and so may continue to incur charges. Refer to the original
plan for more information.
To suppress this error for the future 'destroy' runs, you can add the CLI
flag "-suppress-forget-errors".
```

That non-zero exit is why `destroy = false` is not in the example directory, which CI applies and destroys.

### `enabled` (1.11)

`enabled` replaces the `count = var.x ? 1 : 0` idiom for zero-or-one resources and modules. It sits **inside `lifecycle`**, so it cannot clash with provider arguments named `enabled`:

```hcl
resource "local_file" "debug_dump" {
  filename = "${local.env_dir}/debug.json"
  content  = jsonencode(var.services)

  lifecycle {
    enabled = var.debug
  }
}

output "debug_dump_path" {
  # A disabled resource evaluates to null: guard every attribute access.
  value = try(local_file.debug_dump.filename, null)
}
```

- The address has no index: `local_file.debug_dump`, not `local_file.debug_dump[0]`. Switching from `count` to `enabled` moves the state automatically, with no `moved` block.
- It cannot be combined with `count` or `for_each`, and the value must be known at plan time and must not be sensitive, ephemeral or null.
- Setting it to `false` on an existing resource **destroys** the object.
- Be careful when comparing a whole resource to `null`. `local_file` has a deprecated sensitive attribute (`sensitive_content`), so `local_file.debug_dump == null ? ... : ...` makes the output "refer to sensitive values" and triggers a deprecation warning. `try(<resource>.<attr>, null)` avoids both.

### `create_before_destroy` propagates

If resource B has `create_before_destroy` and depends on A, then when A must be replaced OpenTofu also replaces A create-before-destroy, even though A does not set it. Otherwise the graph would need A destroyed (before B is replaced) and A created (before B) at the same time, which is a cycle. With `terraform_data.app` (CBD) depending on `terraform_data.base` (no CBD):

```text
  # terraform_data.app will be updated in-place
  # terraform_data.base must be replaced
+/- resource "terraform_data" "base" {
Plan: 1 to add, 1 to change, 1 to destroy.
```

`+/-` means create-then-destroy; a normal replacement prints `-/+`. Watch for this with resources whose names must be unique: the new and old objects exist at the same time.

[↑ Back to TOC](#table-of-contents)

---

## Custom Conditions and `check` Blocks

| Mechanism | Lives in | Can reference | On failure | Evaluated |
|---|---|---|---|---|
| `validation` | `variable` | the variable, and (newer releases) other variables/locals | **error** | as soon as the value is known |
| `precondition` | `lifecycle` of a resource/data/ephemeral; `output` | anything in the module | **error**, blocks the resource | before the resource is planned, as soon as the values are known |
| `postcondition` | `lifecycle` of a resource/data/ephemeral | `self`, anything in the module | **error**, blocks dependants | after the resource is planned (if the values are known) and again after apply |
| `check` + `assert` | top level | anything, plus one scoped `data` block | **warning** only | at the end of every plan and apply |

A condition is evaluated as soon as everything it references is known. That can be at plan time, not just at apply.

### The `fileexists(self.filename)` trap

An earlier version of this module used this postcondition:

```hcl
postcondition {
  condition     = fileexists(self.filename) # don't do this
  error_message = "missing"
}
```

`self.filename` is known during plan, so OpenTofu evaluates the condition **while planning**, before the file exists. The very first plan fails:

```text
Error: Resource postcondition failed

  on main.tf line 55, in resource "local_file" "cfg":
  55:       condition     = fileexists(self.filename)
    ├────────────────
    │ self.filename is "./out/cfg.txt"

missing
```

Postconditions should test **attributes the provider returns**, not the outside world. A condition on a computed attribute is deferred until the value is known. From [`solutions/ex3`](solutions/ex3/main.tf):

```hcl
postcondition {
  # output_size is unknown on the first plan -> checked after apply.
  # On later plans the value comes from state -> checked during plan.
  condition     = self.output_size <= var.max_bundle_bytes
  error_message = "Bundle is ${self.output_size} bytes, above the ${var.max_bundle_bytes}-byte limit."
}
```

With the bundle already applied, `tofu plan -var max_bundle_bytes=100` fails at plan time:

```text
Error: Resource postcondition failed

  on main.tf line 88, in resource "archive_file" "bundle":
  88:       condition     = self.output_size <= var.max_bundle_bytes
    ├────────────────
    │ self.output_size is 665
    │ var.max_bundle_bytes is 100

Bundle is 665 bytes, above the 100-byte limit.
```

To check the outside world ("is the file really on disk and correct?"), use a `check` block.

### `check` blocks with scoped data sources

A `check` block can contain one `data` block that only it can see. Everything in a check, including errors from that data source, becomes a **warning**:

```hcl
# solutions/ex3/checks.tf
check "config_on_disk" {
  data "local_file" "rendered" {
    filename = "${local.env_dir}/dynamic-config.json"
  }

  assert {
    condition     = jsondecode(data.local_file.rendered.content).environment == var.environment
    error_message = "${local.env_dir}/dynamic-config.json on disk does not match environment ${var.environment}."
  }
}
```

On a clean directory the file does not exist yet. Plan still succeeds, with a warning:

```text
Warning: Read local file data source error
...
+Original Error: open out/dev/dynamic-config.json: no such file or directory
```

After an apply, overwrite the file by hand and plan again. The check catches the drift:

```text
Warning: Check block assertion failed
    │ data.local_file.rendered.content is "{\"environment\":\"dev\"}\n"
    │ var.environment is "prod"
    │ Diff:
    │     "dev" -> "prod"
out/prod/dynamic-config.json on disk does not match environment prod.
```

Two details:

- **Do not reference the resource being checked.** `filename = local_file.dynamic_config.filename` creates a dependency, so whenever that resource has pending changes the read is deferred ("will be read during apply") and plan prints `Warning: Check block assertion known after apply` instead of a result. Build the path from the same locals instead.
- A scoped data source is always planned as a read so the check can be re-run after apply:

  ```text
    # data.local_file.rendered will be read during apply
    # (config will be reloaded to verify a check block)
   <= data "local_file" "rendered" {
  Plan: 0 to add, 0 to change, 0 to destroy.
  ```

  As a result, `tofu plan -detailed-exitcode` returns **2** ("changes present") even when nothing will change. Drift-detection jobs that rely on the exit code must take that into account.
- `check` blocks run on every plan and apply, which makes them good for continuous drift and health checks (see [Module 13](../13-healthcheck/13-healthcheck.md)). In `tofu test`, `expect_failures` can target a check ([Module 11](../11-testing/11-testing.md)).

The simpler `check` in [`examples/checks.tf`](examples/checks.tf) has no data block. Try `tofu plan -var='services={}'`:

```text
Warning: Check block assertion failed

  on checks.tf line 7, in check "has_active_services":
   7:     condition     = length(local.active_services) > 0
    ├────────────────
    │ local.active_services is object with no attributes

No service is enabled: the manifest will be empty.
```

[↑ Back to TOC](#table-of-contents)

---

## Refactoring with `moved` and `removed`

The basics, renaming a resource and moving it into a module or between `count`/`for_each` keys, are in [Module 05](../05-state-management/05-state-management.md). These are the advanced cases.

### Moving between resource types (1.10)

Since 1.10, `moved` can change the **resource type** when the target provider implements state migration from the source type. The built-in `terraform_data` accepts `null_resource`, which is the standard way off the `null` provider:

```hcl
resource "terraform_data" "post_deploy" {
  triggers_replace = { # was: triggers = { ... }
    config_id   = random_id.project.hex
    environment = var.environment
  }
  provisioner "local-exec" { command = "echo ..." }
}

moved {
  from = null_resource.post_deploy
  to   = terraform_data.post_deploy
}
```

```text
  # null_resource.post_deploy has moved to terraform_data.post_deploy
Plan: 0 to add, 0 to change, 0 to destroy.
```

No replacement means the provisioner does not run again. Once that apply is done the state no longer mentions `null_resource`, and the next `tofu init` drops `hashicorp/null` from `.terraform.lock.hcl` if nothing else requires it. Exercise 2 walks through this.

Rules for `moved`:

- Keep `moved` blocks until every state that could hold the old address has been applied. For a published module that means **a long time**, because callers upgrade at their own pace. Collect them in a `refactor.tf` or `moved.tf`.
- Chains work (`A → B`, later `B → C`); OpenTofu follows them.
- `moved` cannot cross state boundaries (two root modules or two workspaces). For that, use `removed` in one and `import` in the other.

### `removed` with `lifecycle` and destroy-time provisioners (1.10)

`removed` (1.7) records that a resource left the configuration. Since 1.10 it accepts a `lifecycle` block and provisioners:

```hcl
# Stop managing, keep the object.
removed {
  from = local_file.keep
  lifecycle {
    destroy = false
  }
}

# Destroy it, and run a clean-up command first.
removed {
  from = local_file.scratch
  lifecycle {
    destroy = true
  }
  provisioner "local-exec" {
    when    = destroy
    command = "echo cleaning up ${self.filename}"
  }
}
```

```text
local_file.scratch: Destroying... [id=d969831eb8a99cff8c02e681f43289e5d3d69664]
local_file.scratch: Provisioning with 'local-exec'...
local_file.scratch (local-exec): Executing: ["/bin/sh" "-c" "echo cleaning up ./scratch.txt"]
local_file.scratch (local-exec): cleaning up ./scratch.txt
local_file.scratch: Destruction complete after 0s
```

**Always write the `lifecycle` block.** Without it, OpenTofu **forgets** the object rather than destroying it, warns, and skips the destroy-time provisioner:

```text
Warning: Missing lifecycle from the removed block
...
It is recommended for each 'removed' block configured to have also the
'lifecycle' block defined. By not specifying if the resource should be
destroyed or not, could lead to unwanted behavior.
...
Plan: 0 to add, 0 to change, 0 to destroy, 2 to forget.
```

`removed` vs `lifecycle { destroy = false }`: `removed` is for a resource you are deleting from the configuration now. `destroy = false` is a standing policy on a resource that is still configured, for whenever it would be destroyed (replaced, `enabled = false`, `tofu destroy`).

[↑ Back to TOC](#table-of-contents)

---

## Import at Scale

The `import` block was inherited from Terraform 1.5 when OpenTofu forked, and has been in OpenTofu since 1.6. [Module 05](../05-state-management/05-state-management.md) covers a single import. Runnable code for this section is in [`examples/import/`](examples/import/main.tf). `local_file` and `random_pet` do not support import; `random_string`, `random_integer`, `random_id` and `random_password` do.

### `import` with `for_each` (1.7)

```hcl
variable "existing_tokens" {
  type    = map(string)
  default = { dev = "devtoken01", prod = "prodtoken9" }
}

import {
  for_each = var.existing_tokens
  to       = random_string.token[each.key]
  id       = each.value
}

resource "random_string" "token" {
  for_each = var.existing_tokens
  length   = 10
}
```

```text
random_string.token["dev"]: Preparing import... [id=devtoken01]
random_string.token["prod"]: Preparing import... [id=prodtoken9]
...
  # random_string.token["dev"] will be imported
  # (imported from "devtoken01")
    resource "random_string" "token" {
        id          = "devtoken01"
        length      = 10
        ...
        special     = true
        upper       = true
    }
Plan: 3 to import, 0 to add, 0 to change, 0 to destroy.
```

**An import plan is a normal plan.** If the configuration differs from what was imported, the same apply imports and then updates, or even replaces, the object. With `special = false` in the resource block, the plan reads:

```text
  # random_string.token["dev"] must be replaced
  # (imported from "devtoken01")
  # Warning: this will destroy the imported resource
-/+ resource "random_string" "token" {
      ~ special     = true -> false # forces replacement
Plan: 2 to import, 2 to add, 0 to change, 2 to destroy.
```

Read every import plan for `~` and `-/+` before you apply it. The goal is `N to import, 0 to add, 0 to change, 0 to destroy`.

After the apply, the `import` block is inert. You may delete it or keep it as a record. Either way the next plan shows no changes, because import is skipped for addresses already in state.

### `-generate-config-out`

When you do not want to write the resource block by hand, leave it out, keep the `import` block, and let OpenTofu draft it:

```bash
tofu plan -generate-config-out=generated.tf
```

With only `import { to = random_integer.port  id = "8080,1024,65535" }` and no `resource` block:

```text
  # random_integer.port will be imported
  # (config will be generated)
  # (imported from "8080,1024,65535")
...
Warning: Config generation is experimental
```

```hcl
# __generated__ by OpenTofu from "8080,1024,65535"
resource "random_integer" "port" {
  keepers = null
  max     = 65535
  min     = 1024
  seed    = null
}
```

Then: move the block into your own files, delete attributes that are null or defaults, replace literals with references, and plan until it shows only imports. Limits: the feature is experimental, the target file must not exist yet, and it does **not** work with `for_each` imports. Generate the config for one instance, then turn it into a `for_each` resource.

### `identity` instead of `id` (1.12)

Providers can publish an **identity schema**: a structured description of how an object is identified. Since 1.12 an `import` can use it instead of an opaque string:

```hcl
import {
  to       = aws_instance.web
  identity = { id = "i-abcd1234" } # instead of: id = "i-abcd1234"
}
```

`id` and `identity` are mutually exclusive, and `identity` only works for resource types whose provider supports it. None of the offline providers in this course do (`tofu providers schema -json` shows no identity schemas for them), so this snippet is not runnable here.

[↑ Back to TOC](#table-of-contents)

---

## Ephemeral Values and Write-Only Attributes

Since 1.11, values can be **ephemeral**: they exist only during one plan or apply and are never written to state or plan files. This is the brief version; [Module 15 — Security & Policy](../15-security-and-policy/15-security-and-policy.md) goes deeper. Runnable code: [`examples/ephemeral/`](examples/ephemeral/main.tf).

| Construct | Syntax | Notes |
|---|---|---|
| Ephemeral variable | `variable "x" { ephemeral = true }` | Pass again with `-var` when you `tofu apply <planfile>` (1.11+) |
| Ephemeral output | `output "x" { ephemeral = true }` | **Child modules only**; a root module output cannot be ephemeral |
| Ephemeral resource | `ephemeral "tls_private_key" "ca" { ... }` | Opened on every plan and apply, never stored; `lifecycle` takes only pre/postconditions |
| Write-only attribute | `private_key_pem_wo = ...` | Accepts ephemeral values; always `null` in state; usually paired with a `*_wo_version` |
| `ephemeralasnull(v)` | function | Returns `v` with every ephemeral part replaced by `null` |

Ephemeral values may flow into other ephemeral things, write-only attributes, locals, provider configuration, provisioners and `connection` blocks. Anywhere else is an error:

```text
Error: Ephemeral value used in non-ephemeral context

  with terraform_data.leak,
  on main.tf line 7, in resource "terraform_data" "leak":
   7:   input = var.deploy_token

Attribute ".input" is referencing an ephemeral value but ephemeral values can
be referenced only by other ephemeral attributes or by write-only ones.
```

The example creates a CA certificate whose private key never touches the state:

```hcl
ephemeral "tls_private_key" "ca" {
  algorithm = "ED25519"
}

resource "tls_self_signed_cert" "ca" {
  private_key_pem_wo         = ephemeral.tls_private_key.ca.private_key_pem
  private_key_pem_wo_version = 1 # bump to make the provider use a new value
  validity_period_hours      = 24
  is_ca_certificate          = true
  allowed_uses               = ["cert_signing", "crl_signing"]
  subject {
    common_name = "course-demo-ca"
  }
}
```

```text
      + private_key_pem_wo         = (write-only attribute)
      + private_key_pem_wo_version = 1
```

After `tofu apply`, `grep -c 'PRIVATE KEY' terraform.tfstate` prints `0`, and the state holds `"private_key_pem_wo": null`. Compare a regular `resource "tls_private_key"`, which stores the key in plain text in state.

`ephemeralasnull()` lets a root module expose the non-secret parts of a structure:

```hcl
output "bootstrap_info" {
  value = ephemeralasnull({ token = var.deploy_token, token_kind = "deploy" })
}
```

```text
bootstrap_info = {
  "token" = tostring(null)
  "token_kind" = "deploy"
}
```

Because a write-only value is never stored, OpenTofu cannot see when it changes. That is what the `*_wo_version` companion argument is for: change it to send the new value.

[↑ Back to TOC](#table-of-contents)

---

## Provider `for_each`

Since 1.9 an **aliased** provider block can have `for_each`, which creates one provider instance per key. Each resource instance picks one with `provider = <type>.<alias>[<key>]`. In practice the key is a region or an account; in [`examples/providers.tf`](examples/providers.tf) it is a peer name, because `random` takes no settings:

```hcl
provider "random" {
  alias    = "by_peer"
  for_each = setunion(var.peer_environments, var.retiring_peers)
}

resource "random_pet" "peer" {
  for_each = var.peer_environments
  provider = random.by_peer[each.key]
  prefix   = each.key
}
```

Why `setunion(...)` and not simply `var.peer_environments`? OpenTofu needs a provider instance to **destroy** the resources it created. If the provider and the resource share one collection, removing a key removes both at once. `tofu validate` warns about this:

```text
Warning: Provider configuration for_each matches resource
...
OpenTofu relies on a provider instance to destroy resource instances that are
associated with it, and so the provider instance must outlive all of its
resource instances by at least one plan/apply round.
```

If you ignore the warning and remove a key, the plan fails:

```text
Error: Provider instance not present

To work with random_pet.peer["green"] its original provider instance at
provider["registry.opentofu.org/hashicorp/random"].by_peer["green"] is
required, but it has been removed.
```

With a separate `retiring_peers` set, retiring `green` takes two steps:

```bash
tofu apply -var 'peer_environments=["blue"]' -var 'retiring_peers=["green"]'  # destroys random_pet.peer["green"]
tofu apply -var 'peer_environments=["blue"]'                                   # drops the provider instance
```

Other rules:

- Only **aliased** provider blocks may use `for_each`, and the keys must be known at plan time.
- A module that contains its own `provider` blocks cannot be called with `count`, `for_each` or `enabled`. Instead, pass a provider instance in: `providers = { random = random.by_peer["blue"] }`.

[↑ Back to TOC](#table-of-contents)

---

## Sensitive Values: What They Do and Do Not Protect

[Module 04](../04-variables-and-outputs/04-variables-and-outputs.md) introduces `sensitive = true`. Three facts are easy to get wrong:

**1. A root output that touches a sensitive value must say so.** Marks propagate through expressions, and OpenTofu does not silently strip them. It refuses the output:

```hcl
output "pw" {
  value = random_password.db.result
}
```

```text
Error: Output refers to sensitive values

  on main.tf line 41:
  41: output "pw" {

To reduce the risk of accidentally exporting sensitive data that was intended
to be only internal, OpenTofu requires that any root module output containing
sensitive data be explicitly marked as sensitive, to confirm your intent.

If you do intend to export this data, annotate the output value as sensitive
by adding the following argument:
    sensitive = true
```

Add `sensitive = true` (shown as `pw = <sensitive>`), or use `nonsensitive()` if you have checked that the derived value is safe, such as a length or a hash.

**2. Sensitive is a display mark, not encryption.** After the apply above, `jq '.resources[] | select(.type=="random_password") | .instances[0].attributes.result' terraform.tfstate` prints the password in clear text, and `tofu output -raw pw` prints it too. Protect the state with [state encryption](../09-backends-and-remote-state/09-backends-and-remote-state.md) and backend access control, or keep the secret out of state entirely with [ephemeral values](#ephemeral-values-and-write-only-attributes).

**3. Marks spread to whole objects.** A reference to a whole resource (`local_file.x`) is sensitive if any attribute is. Reference specific attributes in outputs.

[↑ Back to TOC](#table-of-contents)

---

## Complex Types

Object types with `optional()` defaults, `map(object(...))` and validation across collections are covered in [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#complex-variable-patterns), and the `for` expressions behind them in [Module 08](../08-functions-and-expressions/08-functions-and-expressions.md). The example's `var.services` brings them together: optional attributes with defaults, two validations, a filtered map (`local.active_services`) that drives a `dynamic` block, a `check`, and an Exercise 3 precondition.

Patterns specific to advanced modules:

- **Normalise once, in a local.** Turn loose input into one fully typed shape (`{ for k, v in var.services : k => merge(local.defaults, v) }`), then let every resource read the local, not the variable.
- **Prefer maps keyed by a stable name over lists** for anything that feeds `for_each` or `dynamic`. With a list, removing one element renumbers the rest; with a map, nothing else moves.
- **Validate relationships in preconditions** when they involve resources or data sources; variable validation can only see variables and locals.

[↑ Back to TOC](#table-of-contents)

---

## DAG Internals and Parallelism

[Module 01](../01-introduction/01-introduction.md#the-dependency-graph-dag) explains the idea of the dependency graph. Here is what OpenTofu actually builds.

### What is in the graph

`tofu graph` prints the graph in DOT format. Besides resources, it contains variables, locals, outputs, `check` blocks, and **provider nodes with separate "close" nodes**. The `-type` flag picks which graph you see: `plan` (default), `plan-refresh-only`, `plan-destroy`, or `apply` (with `-plan=<file>`). An excerpt from the example (provider edges removed):

```text
"archive_file.bundle (expand)" -> "local.sections (expand)"
"local_file.dynamic_config (expand)" -> "random_id.project (expand)"
"local_file.dynamic_config (expand)" -> "terraform_data.config_revision (expand)"
"null_resource.post_deploy (expand)" -> "local_file.dynamic_config (expand)"
"random_pet.peer (expand)" -> "var.peer_environments (expand, reference)"
"check.has_active_services (expand)" -> "local.active_services (expand)"
```

An edge `A -> B` means "A needs B". The same dependencies, simplified:

```mermaid
flowchart BT
    vars["variables"] --> locals["local.env_dir / sections / active_services"]
    vars --> rid["random_id.project"]
    vars --> rev["terraform_data.config_revision"]
    vars --> pet["random_pet.peer[*]"]
    locals --> bundle["archive_file.bundle"]
    locals --> cfg["local_file.dynamic_config"]
    rid --> cfg
    rev --> cfg
    locals --> svc["local_file.service_manifest"]
    rid --> rep["local_file.legacy_report"]
    cfg --> post["null_resource.post_deploy"]
    svc --> post
    rep --> post
    locals --> chk["check.has_active_services"]
```

`(expand)` nodes are the static nodes for a block. During the walk each expands into one node per instance once `count`/`for_each` is known, which is why `for_each` keys must be known before anything that depends on them can be planned. The provider `(close)` node depends on every resource using that provider, so the plugin process stays up until its last resource is done.

### The walk

- Workers take any node whose dependencies are complete. At most `-parallelism=N` (default **10**) of them run at the same time. Provider calls are the slow part, so on large graphs that is usually where the limit matters.
- A **destroy** walk uses the reversed edges: dependants first.
- `create_before_destroy` changes the edges for replacements (see [above](#create_before_destroy-propagates)).
- `depends_on` adds an edge without data. It is needed for `null_resource.post_deploy` in the example, but each extra edge reduces parallelism. On data sources it can also defer reads to apply time (see [Module 03](../03-providers-and-resources/03-providers-and-resources.md)).

```bash
tofu apply -parallelism=1   # one node at a time: deterministic logs for debugging
tofu apply -parallelism=30  # more provider calls at once; watch API rate limits
```

`-parallelism` limits concurrency within one run. It does not lock anything; state locking does that ([Module 05](../05-state-management/05-state-management.md)).

### Cycles

Two resources that reference each other:

```hcl
resource "terraform_data" "a" { input = terraform_data.b.output }
resource "terraform_data" "b" { input = terraform_data.a.output }
```

```text
Error: Cycle: terraform_data.b, terraform_data.a
```

Common causes in real code: two security groups whose rules refer to each other (fix: separate rule resources), a module output fed back into the same module's input, and `create_before_destroy` mixed with resources that cannot be created twice. `tofu graph -draw-cycles` colours the cycle edges.

### Visualising

```bash
tofu graph -type=plan | dot -Tsvg > graph.svg   # needs Graphviz
```

For anything larger than a toy configuration, the raw DOT is often more useful filtered (`grep -- '->' | grep -v provider`) than rendered.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

All exercises start from [`examples/`](examples/). Run them in a scratch copy if you want to keep the original:

```bash
cp -r modules/12-advanced-patterns/examples /tmp/m12 && cd /tmp/m12
tofu init
```

### Exercise 1 — Easy: Dynamic blocks

1. Apply with one section, then preview four:

   ```bash
   tofu apply -var="section_count=1" -auto-approve
   tofu plan  -var="section_count=4"
   ```

   The plan replaces `archive_file.bundle` and lists three new `+ source { # forces replacement` blocks (`section-2.json` … `section-4.json`). Why "replacement" and not "update"? (Look at what `archive_file` produces.)
2. Run `tofu plan -var="section_count=1" -var="include_readme=false"` and find the removed `README.txt` block.
3. Add a third `dynamic "source"` block that writes `services/<name>.json` for every **enabled** service. Iterate `local.active_services` with `iterator = svc`, and include `port`, `protocol` and `replicas`. Plan, apply, then `unzip -l out/dev/bundle.zip`.

Solution: [`solutions/ex1/main.tf`](solutions/ex1/main.tf). See the [README](solutions/ex1/README.md).

### Exercise 2 — Medium: Refactor without destroying anything

The example ships two legacy blocks, `local_file.legacy_report` and `null_resource.post_deploy`. Rename the first to `local_file.app_report`, and migrate the second to `terraform_data.post_deploy` (`triggers` becomes `triggers_replace`), with **zero** creates or destroys.

```bash
tofu apply -auto-approve        # creates both legacy objects; the provisioner runs once
# edit main.tf: rename/migrate the two blocks, update depends_on,
# add two moved blocks (e.g. in refactor.tf)
tofu plan                       # expect: "has moved to" twice, Plan: 0 to add, 0 to change, 0 to destroy
tofu apply -auto-approve        # no provisioner output: nothing was recreated
tofu state list                 # local_file.app_report, terraform_data.post_deploy
```

Then remove the `null` provider from `versions.tf` and run `tofu init` again. What happens to `.terraform.lock.hcl`?

Solution: [`solutions/ex2/`](solutions/ex2/), with the moves in [`refactor.tf`](solutions/ex2/refactor.tf).

### Exercise 3 — Hard: Guard rails

Extend the example with:

- a **precondition** on `archive_file.bundle`: every enabled service has `port > 0`
- a **postcondition** on `archive_file.bundle`: `self.output_size <= var.max_bundle_bytes`
- a **`check`** block with a scoped `data "local_file"` that reads `out/<env>/dynamic-config.json` and asserts that its `environment` matches `var.environment`

Then confirm each guard fires:

```bash
# Existing precondition: fails, approved_by is empty for prod
tofu apply -var="environment=prod" -auto-approve

# Succeeds
tofu apply -var="environment=prod" -var="approved_by=alice" -auto-approve

# Your postcondition: fails at plan time, because output_size is known from state
tofu plan -var="environment=prod" -var="approved_by=alice" -var="max_bundle_bytes=100"

# Your precondition
tofu plan -var="environment=prod" -var="approved_by=alice" -var='services={api={port=0}}'

# Your check: tamper with the file, then plan; expect a warning, not an error
echo '{"environment":"dev"}' > out/prod/dynamic-config.json
tofu plan -var="environment=prod" -var="approved_by=alice"

tofu destroy -var="environment=prod" -var="approved_by=alice" -auto-approve
```

Solution: [`solutions/ex3/`](solutions/ex3/). Explain why the check reads the file by path instead of through `local_file.dynamic_config.filename`.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. Can you generate a `lifecycle` block with `dynamic`? Why or why not?
   <details><summary>Answer</summary>No. <code>dynamic</code> only generates nested blocks defined by the resource type's schema (or provider/provisioner blocks). <code>lifecycle</code>, <code>provisioner</code> and other meta-argument blocks are handled by OpenTofu itself, and the result is <code>Blocks of type "lifecycle" are not expected here.</code></details>

2. A postcondition `fileexists(self.filename)` fails on the very first `tofu plan`. Why, and what should you do instead?
   <details><summary>Answer</summary><code>self.filename</code> is known during plan, so OpenTofu evaluates the condition while planning, before the file exists. Postconditions should test attributes the provider returns (for example <code>self.output_size</code>). Use a <code>check</code> block with a scoped data source to verify the outside world; its failures are warnings.</details>

3. You want `local_file.config` replaced whenever `var.revision` changes. Why does `replace_triggered_by = [var.revision]` not work, and what does?
   <details><summary>Answer</summary><code>replace_triggered_by</code> accepts only references to managed resources, their instances or attributes. Wrap the value in <code>resource "terraform_data" "rev" { input = var.revision }</code> and reference <code>terraform_data.rev</code>. Since 1.12, a replacement of the referenced resource also triggers it, not just an update.</details>

4. What is the difference between `removed { from = X lifecycle { destroy = false } }` and `lifecycle { destroy = false }` on a resource?
   <details><summary>Answer</summary><code>removed</code> is a one-time instruction for a resource that has left the configuration: forget it, or destroy it (optionally running destroy-time provisioners). <code>lifecycle { destroy = false }</code> (1.12) is a standing policy on a resource that is still configured: whenever it would be destroyed (replacement, <code>enabled = false</code>, <code>tofu destroy</code>), forget it instead. <code>tofu destroy</code> then exits non-zero unless you pass <code>-suppress-forget-errors</code>.</details>

5. Your `import` plan says `Plan: 2 to import, 2 to add, 0 to change, 2 to destroy.` What happened, and is it safe to apply?
   <details><summary>Answer</summary>Not safe. The configuration does not match the imported objects, and some argument forces replacement, so the apply would import and then destroy and recreate them (the plan prints "Warning: this will destroy the imported resource"). Change the configuration until the plan shows only imports.</details>

6. Why can a root module not simply output an ephemeral variable, and what can it do instead?
   <details><summary>Answer</summary>Root module outputs are written to state, and ephemeral values must never be persisted, so a root output cannot be <code>ephemeral</code>. Use <code>ephemeralasnull()</code> to output the structure with the ephemeral parts set to null, or keep the value inside ephemeral contexts (child module ephemeral outputs, write-only attributes, provisioners, provider configuration).</details>

7. You wrote `provider "aws" { alias = "r"  for_each = var.regions }` and `resource ... { for_each = var.regions  provider = aws.r[each.key] }`. What breaks when you remove a region, and how do you avoid it?
   <details><summary>Answer</summary>The provider instance for that region disappears in the same plan that needs it to destroy the region's resources: <code>Error: Provider instance not present</code>. Give the provider a superset, for example <code>setunion(var.regions, var.retiring_regions)</code>. Destroy the resources first, then drop the provider key in a second apply.</details>

8. Resource B has `create_before_destroy = true` and depends on A, which has no lifecycle settings. A must be replaced. Which order does OpenTofu use for A?
   <details><summary>Answer</summary>Create-before-destroy (<code>+/-</code>). The setting propagates to the dependencies of a CBD resource; otherwise the ordering constraints would form a cycle.</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu: `dynamic` blocks](https://opentofu.org/docs/language/expressions/dynamic-blocks/)
- [OpenTofu: Resource behaviour and `lifecycle`](https://opentofu.org/docs/language/resources/behavior/)
- [OpenTofu: The `enabled` meta-argument](https://opentofu.org/docs/language/meta-arguments/enabled/)
- [OpenTofu: Custom conditions](https://opentofu.org/docs/language/expressions/custom-conditions/)
- [OpenTofu: `check` blocks](https://opentofu.org/docs/language/checks/)
- [OpenTofu: Refactoring with `moved`](https://opentofu.org/docs/language/modules/develop/refactoring/)
- [OpenTofu: `import` blocks](https://opentofu.org/docs/language/import/)
- [OpenTofu: Generating configuration](https://opentofu.org/docs/language/import/generating-configuration/)
- [OpenTofu: Ephemerality](https://opentofu.org/docs/language/ephemerality/)
- [OpenTofu: Provider configuration (`for_each`)](https://opentofu.org/docs/language/providers/configuration/)
- [OpenTofu: `tofu graph`](https://opentofu.org/docs/cli/commands/graph/)
- OpenTofu release notes: [1.7](https://github.com/opentofu/opentofu/releases/tag/v1.7.0), [1.9](https://github.com/opentofu/opentofu/releases/tag/v1.9.0), [1.10](https://github.com/opentofu/opentofu/releases/tag/v1.10.0), [1.11](https://github.com/opentofu/opentofu/releases/tag/v1.11.0), [1.12](https://github.com/opentofu/opentofu/releases/tag/v1.12.0)

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Topic | Key takeaway | Since |
|---|---|---|
| `dynamic` | Generates schema-defined nested blocks; `iterator = name` (no quotes); `cond ? [1] : []` for optional blocks; prefer standalone resources when they exist | — |
| `replace_triggered_by` | Resource references only; wrap values in `terraform_data`; also fires on replacement | 1.12 |
| `prevent_destroy` | May reference variables; a triggered replacement is a destroy | 1.12 |
| `destroy = false` | Forget instead of destroy; `tofu destroy` exits non-zero | 1.12 |
| `enabled` | Inside `lifecycle`; zero-or-one without `[0]`; disabled resource is `null`, use `try()` | 1.11 |
| Conditions | Evaluated as soon as values are known, often at plan time; postconditions test provider results | — |
| `check` | Warnings only; one scoped `data` block; don't reference the resource you check | inherited (1.6) |
| `moved` across types | `null_resource` → `terraform_data` with no replacement | 1.10 |
| `removed` + lifecycle/provisioner | Always state `destroy = true/false` explicitly | 1.7 / 1.10 |
| `import` + `for_each` | Import plans are normal plans; aim for "N to import, 0 to change"; import blocks may stay | 1.7 |
| `-generate-config-out` | Experimental; no `for_each`; review and tidy the result | inherited (1.6) |
| `import { identity }` | Structured IDs where the provider supports them | 1.12 |
| Ephemeral / write-only | Never in state or plan; `*_wo_version` to rotate; `ephemeralasnull()` for root outputs | 1.11 |
| Provider `for_each` | Aliased providers only; provider keys must be a superset of resource keys | 1.9 |
| Sensitive | Root outputs must declare it; still plaintext in state | — |
| DAG | `(expand)` nodes, provider close nodes, `-parallelism` default 10, reversed for destroy | — |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 13 — Health Checks](../13-healthcheck/13-healthcheck.md)**

Put `check` blocks, drift detection and scripted verification together into a repeatable health check for your OpenTofu deployments.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
