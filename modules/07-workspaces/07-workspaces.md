# Module 07 — Workspaces

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-07-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Intermediate-yellow)](.)
[![Time](https://img.shields.io/badge/Time-75%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [What Workspaces Are (and Aren't)](#what-workspaces-are-and-arent)
  - [What a Workspace Is](#what-a-workspace-is)
  - [`terraform.workspace`](#terraformworkspace)
  - [What a Workspace Is NOT](#what-a-workspace-is-not)
- [Workspace CLI Commands](#workspace-cli-commands)
  - [Deleting Workspaces](#deleting-workspaces)
  - [`TF_WORKSPACE`](#tf_workspace)
- [Where Workspace State Lives](#where-workspace-state-lives)
  - [Local Backend](#local-backend)
  - [S3 Backend](#s3-backend)
  - [Backend Support](#backend-support)
- [Per-Workspace Configuration Patterns](#per-workspace-configuration-patterns)
  - [Pattern 1: Direct `terraform.workspace` Comparison](#pattern-1-direct-terraformworkspace-comparison)
  - [Pattern 2: Lookup Map](#pattern-2-lookup-map)
  - [Pattern 3: Per-Workspace Variable Files](#pattern-3-per-workspace-variable-files)
- [Protecting an Environment: Dynamic `prevent_destroy`](#protecting-an-environment-dynamic-prevent_destroy)
- [Reading Another Workspace's Outputs](#reading-another-workspaces-outputs)
- [Workspace Limitations and Anti-Patterns](#workspace-limitations-and-anti-patterns)
  - [Limitation 1: One Backend, One Set of Permissions](#limitation-1-one-backend-one-set-of-permissions)
  - [Limitation 2: Wrong-Workspace Accidents](#limitation-2-wrong-workspace-accidents)
  - [Limitation 3: Same Shape Everywhere](#limitation-3-same-shape-everywhere)
  - [Limitation 4: Not Every Backend Supports Them](#limitation-4-not-every-backend-supports-them)
  - [Anti-Pattern: Workspace Logic Everywhere](#anti-pattern-workspace-logic-everywhere)
- [Alternatives to Workspaces](#alternatives-to-workspaces)
  - [Directory per Environment (Recommended for Most Teams)](#directory-per-environment-recommended-for-most-teams)
  - [Variable-Driven Backend Keys (Early Evaluation)](#variable-driven-backend-keys-early-evaluation)
  - [Terragrunt](#terragrunt)
  - [Promoting Changes Between Environments](#promoting-changes-between-environments)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Create and Inspect Workspaces](#exercise-1--easy-create-and-inspect-workspaces)
  - [Exercise 2 — Medium: Workspace-Aware Configuration with Dynamic Protection](#exercise-2--medium-workspace-aware-configuration-with-dynamic-protection)
  - [Exercise 3 — Hard: Workspace vs Directory Comparison](#exercise-3--hard-workspace-vs-directory-comparison)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Workspaces let one OpenTofu configuration manage several independent states. They are often used for environments (dev, staging, prod) or for short-lived copies of an environment.

This module covers the whole workspace feature, including its limitations, and compares it with the main alternative, one directory (root module) per environment, so you can make an informed choice.

The runnable examples are in [`examples/`](examples/):

| Path | What it shows |
|---|---|
| [`examples/main.tf`](examples/main.tf) | One configuration, settings looked up from `terraform.workspace`, dynamic `prevent_destroy` |
| [`examples/envs/*.tfvars`](examples/envs/) | Per-workspace variable files |
| [`examples/directory-per-env/`](examples/directory-per-env/) | The same idea as separate root modules sharing `modules/app` |

### Learning objectives

By the end of this module you can:

- Create, select, list and delete workspaces, including `select -or-create`, `delete -force` and `TF_WORKSPACE`
- Explain where each backend stores workspace state, and which backends support workspaces
- Vary configuration per workspace with lookups and `-var-file`, and protect one environment with a dynamic `prevent_destroy` (OpenTofu 1.12+)
- Read another workspace's outputs with `terraform_remote_state`
- Explain why workspaces are not an access-control boundary, and choose between workspaces and directory-per-environment

### Prerequisites

- Modules 05 (state) and 06 (modules) completed
- OpenTofu 1.13 or later, or the course container `ghcr.io/opentofu/opentofu:1.13.12`

[↑ Back to TOC](#table-of-contents)

---

## What Workspaces Are (and Aren't)

### What a Workspace Is

A workspace is a **named state** inside one backend configuration. Each workspace has:
- Its own state file (and its own lock)
- Its own resource lifecycle
- The same configuration code as every other workspace

The `default` workspace always exists, cannot be deleted, and is used when no other workspace is selected.

```bash
tofu workspace show
# default
```

### `terraform.workspace`

Inside the configuration, `terraform.workspace` holds the current workspace name:

```hcl
locals {
  environment = terraform.workspace   # "dev", "staging", "prod" or "default"
}

resource "local_file" "config" {
  filename = "${path.module}/output/${terraform.workspace}/config.txt"
  content  = "Running in workspace: ${terraform.workspace}"
}
```

### What a Workspace Is NOT

A workspace is **not**:
- An **access-control boundary**. Everyone who can use the backend for one workspace can normally read and write all of them, and anyone can run `tofu workspace select prod`. Restricting prod needs backend permissions (for example an S3 bucket policy on the prod prefix) or a separate backend.
- A safe way to keep **credentials** apart. You *can* pick a role, account or region from `terraform.workspace` (for example `assume_role { role_arn = local.roles[terraform.workspace] }`), but the person running OpenTofu still needs credentials that may assume every role. That is convenient, not isolating.
- A substitute for separate configurations when environments have different architectures.

[↑ Back to TOC](#table-of-contents)

---

## Workspace CLI Commands

The output below is real (OpenTofu 1.13, run in [`examples/`](examples/)).

```bash
# Create a new workspace and switch to it
tofu workspace new dev
# Created and switched to workspace "dev"!
#
# You're now on a new, empty workspace. Workspaces isolate their state,
# so if you run "tofu plan" OpenTofu will not see any existing state
# for this configuration.

# Switch to an existing workspace
tofu workspace select staging

# Select, creating it first if needed (handy in CI scripts)
tofu workspace select -or-create qa

# List workspaces (* marks the current one)
tofu workspace list
#   default
#   dev
# * prod
#   staging

# Show the current workspace
tofu workspace show
```

Creating a workspace that already exists fails with a hint:

```
Error: Workspace "prod" already exists

A workspace having the given name already exists.
Use "tofu workspace select prod" to switch to it.
```

### Deleting Workspaces

```bash
tofu workspace select default
tofu workspace delete dev
```

You cannot delete the current workspace, and OpenTofu refuses to delete a workspace whose state still tracks resources:

```
Error: Workspace is not empty

Workspace "dev" is currently tracking the following resource instances:
  - local_file.workspace_files["config"]
  - local_file.workspace_files["notes"]

Deleting this workspace would cause OpenTofu to lose track of any associated
remote objects, which would then require you to delete them manually outside
of OpenTofu. You should destroy these objects with OpenTofu before deleting
the workspace.
```

`tofu workspace delete -force dev` deletes it anyway and warns that the objects are now unmanaged. Use it only when you have destroyed (or deliberately abandoned) the real objects.

### `TF_WORKSPACE`

The `TF_WORKSPACE` environment variable overrides the selected workspace for every command. It is the usual way to choose a workspace in CI, where there is no `.terraform/environment` file from an earlier `select`:

```bash
TF_WORKSPACE=dev tofu state list
# local_file.workspace_files["config"]
# local_file.workspace_files["notes"]
```

While it is set, `tofu workspace select` is refused:

```
Error: The selected workspace is overridden using the TF_WORKSPACE environment variable
```

[↑ Back to TOC](#table-of-contents)

---

## Where Workspace State Lives

### Local Backend

```
terraform.tfstate                          ← "default" workspace
terraform.tfstate.d/dev/terraform.tfstate
terraform.tfstate.d/prod/terraform.tfstate
terraform.tfstate.d/staging/terraform.tfstate
.terraform/environment                     ← the selected workspace name
```

### S3 Backend

The `default` workspace uses `key` directly. Other workspaces are stored under `workspace_key_prefix`, which defaults to `env:`:

```
s3://my-bucket/app/terraform.tfstate                 ← default   (key = "app/terraform.tfstate")
s3://my-bucket/env:/dev/app/terraform.tfstate        ← dev
s3://my-bucket/env:/prod/app/terraform.tfstate       ← prod
```

Set a clearer prefix if you like, and use it in bucket policies:

```hcl
terraform {
  backend "s3" {
    bucket               = "my-bucket"
    key                  = "app/terraform.tfstate"
    region               = "eu-west-1"
    workspace_key_prefix = "workspaces"   # s3://my-bucket/workspaces/prod/app/terraform.tfstate
    use_lockfile         = true
  }
}
```

### Backend Support

Not every backend supports workspaces. See [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md) for the full backend comparison.

| Backend | Multiple workspaces |
|---|---|
| `local`, `s3`, `gcs`, `azurerm`, `pg`, `kubernetes`, `consul`, `cos`, `oss` | Yes |
| `http` | No: only `default` |
| `remote` / `cloud` (TACOS) | Mapped to the platform's own workspaces |

[↑ Back to TOC](#table-of-contents)

---

## Per-Workspace Configuration Patterns

### Pattern 1: Direct `terraform.workspace` Comparison

```hcl
locals {
  is_prod  = terraform.workspace == "prod"
  replicas = local.is_prod ? 3 : 1
}
```

Fine for one or two differences. If `terraform.workspace` appears all over the code, switch to pattern 2.

### Pattern 2: Lookup Map

Keep all per-environment settings in one map, as [`examples/main.tf`](examples/main.tf) does:

```hcl
locals {
  env_config = {
    dev     = { replicas = 1, log_level = "debug", files = { config = "...", notes = "..." } }
    staging = { replicas = 2, log_level = "info", files = { config = "...", notes = "..." } }
    prod    = { replicas = 5, log_level = "warn", files = { config = "...", notes = "...", runbook = "..." } }
  }

  # Unknown workspaces (including "default") fall back to the dev settings
  config = lookup(local.env_config, terraform.workspace, local.env_config["dev"])
}
```

If an unknown workspace should be an error instead of falling back, index directly (`local.env_config[terraform.workspace]`) or add a `check`/precondition.

### Pattern 3: Per-Workspace Variable Files

Keep the values in [`examples/envs/`](examples/envs/) and pass the matching file:

```bash
tofu workspace select prod
tofu apply -var-file=envs/prod.tfvars
```

```hcl
# envs/prod.tfvars
log_level = "warn"
protect   = true
```

Nothing stops you from applying `envs/dev.tfvars` in the `prod` workspace. A wrapper script or CI job that derives the file name from the workspace (`-var-file="envs/${TF_WORKSPACE}.tfvars"`) removes that risk.

[↑ Back to TOC](#table-of-contents)

---

## Protecting an Environment: Dynamic `prevent_destroy`

Before OpenTofu 1.12, `prevent_destroy` only accepted a literal `true` or `false`, so you could not turn it on for prod only. Since **1.12**, it may refer to variables, locals and other symbols in the same module:

```hcl
variable "protect" {
  description = "null = protect only in the prod workspace"
  type        = bool
  default     = null
}

locals {
  protected = coalesce(var.protect, terraform.workspace == "prod")
}

resource "local_file" "workspace_files" {
  for_each = local.config.files
  # ...

  lifecycle {
    prevent_destroy = local.protected
  }
}
```

Real result of `tofu destroy -var-file=envs/prod.tfvars` in the `prod` workspace:

```
Error: Resource instance cannot be destroyed

  on main.tf line 48:
  48: resource "local_file" "workspace_files" {

Resource instance local_file.workspace_files["notes"] has prevent_destroy
set, but the plan calls for it to be destroyed.

To proceed, either disable prevent_destroy for this resource or exclude
instances of this resource from this round using:
    -exclude="local_file.workspace_files"
```

In `dev`, the same command destroys the files. To retire prod on purpose, the override is explicit and reviewable: `tofu destroy -var protect=false`.

`prevent_destroy` only guards OpenTofu operations. It does not stop someone deleting the object outside OpenTofu, or removing the resource block together with the `lifecycle` setting.

[↑ Back to TOC](#table-of-contents)

---

## Reading Another Workspace's Outputs

`terraform_remote_state` reads the `default` workspace unless you set `workspace`:

```hcl
data "terraform_remote_state" "network" {
  backend   = "s3"
  workspace = terraform.workspace   # read the matching workspace of the network stack
  config = {
    bucket = "my-bucket"
    key    = "network/terraform.tfstate"
    region = "eu-west-1"
  }
}
```

Remote state is covered in [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md).

[↑ Back to TOC](#table-of-contents)

---

## Workspace Limitations and Anti-Patterns

### Limitation 1: One Backend, One Set of Permissions

All workspaces share one backend configuration and usually one set of credentials. Workspaces do not stop a dev-only user from selecting `prod`. Real isolation needs separate backends/buckets, accounts or roles, enforced outside OpenTofu.

### Limitation 2: Wrong-Workspace Accidents

The selected workspace is invisible in the code. A `tofu destroy` in the wrong workspace hits the wrong environment. Mitigations: show the workspace in your shell prompt, use `TF_WORKSPACE` in CI, protect prod with dynamic `prevent_destroy`, and review saved plans before applying.

### Limitation 3: Same Shape Everywhere

Workspaces share one configuration. If dev and prod differ a lot (dev uses SQLite, prod uses a managed PostgreSQL cluster), the code fills with conditionals. Use separate root modules instead.

### Limitation 4: Not Every Backend Supports Them

The `http` backend has only `default`. Other platforms map workspaces to their own concepts.

### Anti-Pattern: Workspace Logic Everywhere

```hcl
# ANTI-PATTERN: terraform.workspace in every resource
resource "local_file" "a" {
  filename = "${terraform.workspace}/a.txt"
  content  = terraform.workspace == "prod" ? "x" : (terraform.workspace == "staging" ? "y" : "z")
}
```

Read `terraform.workspace` in **one** place (a `locals` lookup), and let resources use the resulting values.

[↑ Back to TOC](#table-of-contents)

---

## Alternatives to Workspaces

### Directory per Environment (Recommended for Most Teams)

Each environment is its own root module with its own backend configuration and state. Shared code lives in modules. This is [`examples/directory-per-env/`](examples/directory-per-env/):

```
directory-per-env/
├── modules/
│   └── app/            # shared module (protect variable → prevent_destroy)
└── envs/
    ├── dev/main.tf     # module "app" { environment = "dev", replicas = 1 }
    └── prod/main.tf    # module "app" { environment = "prod", replicas = 5, protect = true, extra file }
```

```bash
cd examples/directory-per-env/envs/prod
tofu init
tofu apply
```

```mermaid
flowchart LR
  subgraph W["Workspaces"]
    cfg["one configuration"] --> s1["state: dev"]
    cfg --> s2["state: staging"]
    cfg --> s3["state: prod"]
  end
  subgraph D["Directory per environment"]
    mod["modules/app"]
    dev["envs/dev"] --> mod
    prod["envs/prod"] --> mod
    dev --> ds["dev backend + state"]
    prod --> ps["prod backend + state"]
  end
```

**Advantages:**
- Each environment can have its own backend, account and credentials
- Environments can differ in shape without conditionals
- The directory you are in makes the target obvious
- Changes reach prod only when you change `envs/prod`

**Disadvantages:**
- Some repeated boilerplate per environment (mitigated by modules, or a wrapper such as Terragrunt)
- Applying a change everywhere means running in each directory (usually a CI matrix)

### Variable-Driven Backend Keys (Early Evaluation)

Since OpenTofu 1.8, backend blocks may use variables and locals (*early evaluation*). One configuration can then use a separate state **path** per environment without workspaces:

```hcl
variable "env" {
  type = string
}

terraform {
  backend "s3" {
    bucket       = "my-bucket"
    key          = "app/${var.env}/terraform.tfstate"
    region       = "eu-west-1"
    use_lockfile = true
  }
}
```

```bash
tofu init -reconfigure -var env=prod
tofu apply -var env=prod
```

You still have one shared code path, but the environment is explicit on every command. Pass the same `-var` to `init` and to `plan`/`apply`. Details in [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md).

### Terragrunt

[Terragrunt](https://terragrunt.gruntwork.io/) is a wrapper that generates backend blocks and inputs for directory-per-environment layouts, and can run a command across many directories:

```hcl
# envs/prod/terragrunt.hcl
terraform {
  source = "git::https://github.com/myorg/modules.git//app?ref=v1.0.0"
}

inputs = {
  environment = "prod"
  replicas    = 5
}
```

### Promoting Changes Between Environments

Whichever layout you use, promote **code** (a commit or module version) from dev to staging to prod, and plan each environment separately. Never apply a plan file created for one environment to another. [Module 10](../10-cicd-integration/10-cicd-integration.md) builds this into a pipeline.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/).

### Exercise 1 — Easy: Create and Inspect Workspaces

In [`examples/`](examples/):

1. Create workspaces `dev`, `staging` and `prod`, applying with the matching `envs/<name>.tfvars` in each
2. List the state files under `terraform.tfstate.d/`
3. Run `tofu workspace list` and find the `*` marker
4. Run `tofu state list` in two workspaces and confirm the states differ (prod has a `runbook` file)
5. Without switching, run `TF_WORKSPACE=dev tofu state list`
6. Try to delete a non-empty workspace and read the error, then clean up

Solution: [`solutions/ex1`](solutions/ex1/)

---

### Exercise 2 — Medium: Workspace-Aware Configuration with Dynamic Protection

Build a new configuration that:

1. Uses a lookup map to create 1 file in `dev`, 2 in `staging` and 3 in `prod` (`count`)
2. Writes them to `output/<workspace>/`
3. Sets `prevent_destroy` to true **only** in `prod`, with a break-glass variable `allow_prod_destroy` (needs OpenTofu 1.12+)
4. Outputs the workspace, the replica count and the list of files
5. Applies in all three workspaces with `tofu workspace select -or-create`
6. Shows that `tofu destroy` fails in prod and works with `-var allow_prod_destroy=true`

Solution: [`solutions/ex2`](solutions/ex2/)

---

### Exercise 3 — Hard: Workspace vs Directory Comparison

Compare [`examples/`](examples/) (approach A, workspaces) with [`examples/directory-per-env/`](examples/directory-per-env/) (approach B):

1. Add a `staging` directory to approach B
2. Count the lines of HCL in each approach
3. Describe how you would roll out one change to all three environments in each approach
4. Describe how you would give a team access to only its environment
5. Write a short decision guide: when would you choose each approach?

Solution: [`solutions/ex3`](solutions/ex3/)

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. Where does the local backend store the state of workspace `prod`?

<details><summary>Answer</summary>

`terraform.tfstate.d/prod/terraform.tfstate`. The `default` workspace uses `terraform.tfstate`, and the selected name is stored in `.terraform/environment`.
</details>

2. Your S3 backend has `key = "app/terraform.tfstate"` and no `workspace_key_prefix`. Where is the `dev` workspace's state?

<details><summary>Answer</summary>

`s3://<bucket>/env:/dev/app/terraform.tfstate`. The default prefix is `env:`.
</details>

3. How do you select a workspace in a CI job, creating it if it does not exist?

<details><summary>Answer</summary>

`tofu workspace select -or-create <name>`, or set `TF_WORKSPACE=<name>` for the job. `select -or-create` is the explicit, backend-independent choice. (With the local backend, a plan under an unknown `TF_WORKSPACE` name silently starts from an empty state and the workspace appears in `tofu workspace list` afterwards: a typo is easy to miss.)
</details>

4. Are workspaces a security boundary between dev and prod? Why or why not?

<details><summary>Answer</summary>

No. All workspaces share one backend configuration, and anyone who can use it can select any workspace. Isolation needs separate backends, buckets, accounts or roles with permissions enforced outside OpenTofu.
</details>

5. Can `prevent_destroy` be `terraform.workspace == "prod"`?

<details><summary>Answer</summary>

Yes, from OpenTofu 1.12. Before 1.12 it had to be a literal `true` or `false`.
</details>

6. You run `tofu workspace delete dev` and it fails. Give two possible reasons.

<details><summary>Answer</summary>

`dev` is the current workspace (switch first), or its state still tracks resources (destroy them first, or use `-force` if you really want to abandon them).
</details>

7. Which backend in this course supports only the `default` workspace?

<details><summary>Answer</summary>

The `http` backend.
</details>

8. How can one configuration keep per-environment state paths without workspaces?

<details><summary>Answer</summary>

Use early evaluation (1.8+): put a variable in the backend `key` (for example `key = "app/${var.env}/terraform.tfstate"`) and pass `-var env=...` to `init` and to `plan`/`apply`.
</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu: Workspaces](https://opentofu.org/docs/language/state/workspaces/): the language reference
- [OpenTofu: `tofu workspace` commands](https://opentofu.org/docs/cli/workspaces/): CLI reference
- [OpenTofu: S3 backend](https://opentofu.org/docs/language/settings/backends/s3/): `workspace_key_prefix` and `use_lockfile`
- [OpenTofu: The `lifecycle` meta-argument](https://opentofu.org/docs/language/meta-arguments/lifecycle/): `prevent_destroy` and other options
- [OpenTofu: Backend configuration](https://opentofu.org/docs/language/settings/backends/configuration/): backend blocks, including variables and locals (1.8+)
- [Terragrunt](https://terragrunt.gruntwork.io/): wrapper for directory-per-environment layouts

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| Workspace | Named state inside one backend; same configuration, separate state |
| `terraform.workspace` | The current workspace name; read it once, in a lookup |
| CLI | `new`, `select [-or-create]`, `list`, `show`, `delete [-force]`; `TF_WORKSPACE` overrides |
| Storage | Local: `terraform.tfstate.d/<ws>/`; S3: `<workspace_key_prefix>/<ws>/<key>` |
| Dynamic `prevent_destroy` | 1.12+: protect only prod, with an explicit override |
| Limitations | Not an access-control boundary; easy to target the wrong workspace; same shape everywhere |
| Alternatives | Directory per environment (recommended for prod), variable backend keys (1.8+), Terragrunt |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 08 — Functions & Expressions](../08-functions-and-expressions/08-functions-and-expressions.md)**

Master the built-in functions, `for` expressions, `dynamic` blocks, `templatefile()`, and defensive `try()`/`can()` patterns.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
