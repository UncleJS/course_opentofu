# Module 05 — State Management

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-05-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Intermediate-yellow)](.)
[![Time](https://img.shields.io/badge/Time-120%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
- [What is State and Why It Exists](#what-is-state-and-why-it-exists)
  - [The Core Problem](#the-core-problem)
  - [Why Not Always Query the Provider?](#why-not-always-query-the-provider)
  - [What State Tracks](#what-state-tracks)
- [State File Internals](#state-file-internals)
  - [Top-Level Structure](#top-level-structure)
  - [Resource Instance Structure](#resource-instance-structure)
  - [The `serial` and `lineage` Fields](#the-serial-and-lineage-fields)
- [The Plan/Refresh Cycle in Detail](#the-planrefresh-cycle-in-detail)
  - [Phase 1: Refresh](#phase-1-refresh)
  - [Phase 2: Diff](#phase-2-diff)
  - [Phase 3: Plan Output](#phase-3-plan-output)
  - [`tofu show` and Machine-Readable Plans](#tofu-show-and-machine-readable-plans)
- [Where State Lives: Backends in Brief](#where-state-lives-backends-in-brief)
- [State Locking](#state-locking)
  - [How Locking Works](#how-locking-works)
  - [Lock Timeout](#lock-timeout)
  - [Force-Unlock](#force-unlock)
- [State Operations](#state-operations)
  - [`tofu state list` — List Resources](#tofu-state-list--list-resources)
  - [`tofu state show` — Inspect a Resource](#tofu-state-show--inspect-a-resource)
  - [`tofu state mv` — Change an Address in State](#tofu-state-mv--change-an-address-in-state)
  - [`tofu state rm` — Forget a Resource (Without Destroying)](#tofu-state-rm--forget-a-resource-without-destroying)
  - [`tofu state pull` / `tofu state push`](#tofu-state-pull--tofu-state-push)
  - [`tofu state replace-provider`](#tofu-state-replace-provider)
  - [Imperative `tofu import`](#imperative-tofu-import)
- [Refactoring Without Destroying: moved, removed and import](#refactoring-without-destroying-moved-removed-and-import)
  - [The moved Block](#the-moved-block)
  - [The removed Block](#the-removed-block)
  - [The import Block](#the-import-block)
  - [The Refactoring Lab](#the-refactoring-lab)
- [Forcing Replacement](#forcing-replacement)
- [Targeting and Excluding Resources](#targeting-and-excluding-resources)
- [State Drift](#state-drift)
  - [Common Causes of Drift](#common-causes-of-drift)
  - [Detecting Drift](#detecting-drift)
  - [Remediating Drift](#remediating-drift)
- [State Surgery](#state-surgery)
  - [Pre-Surgery Checklist](#pre-surgery-checklist)
  - [Manual State File Editing](#manual-state-file-editing)
  - [Encrypted State](#encrypted-state)
  - [Splitting a Large State](#splitting-a-large-state)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Inspect the State File](#exercise-1--easy-inspect-the-state-file)
  - [Exercise 2 — Medium: Rename Without Destroying](#exercise-2--medium-rename-without-destroying)
  - [Exercise 3 — Hard: Drift Detection and Remediation Runbook](#exercise-3--hard-drift-detection-and-remediation-runbook)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

State is the cornerstone of how OpenTofu tracks and manages infrastructure. Without state, OpenTofu could not know what resources it manages, whether they have drifted from the desired configuration, or how to safely modify or remove them.

This module is one of the most important in the course. A thorough understanding of state prevents data loss, runaway destroy operations, and the confusion that comes from state corruption or drift. It is also where you learn the everyday refactoring tools (`moved`, `removed`, `import`), so that renaming or reorganising code never has to mean destroying infrastructure.

**Learning objectives.** By the end of this module you will be able to:
- Explain the state file's JSON structure and its important fields (`serial`, `lineage`, `dependencies`)
- Describe the refresh → diff → plan pipeline and what each step reads and writes
- Explain what a backend and a state lock are, and where to learn remote backends (Module 09)
- Use the `tofu state` subcommands (`list`, `show`, `mv`, `rm`, `pull`, `push`, `replace-provider`) safely
- Rename, forget and adopt resources declaratively with `moved`, `removed` and `import` blocks
- Force a replacement with `-replace`, and know why `tofu taint` is deprecated
- Use `-target` and `-exclude` for exceptional situations, and explain their risks
- Detect real drift with `tofu plan -refresh-only` and choose how to remediate it

**Prerequisites:**
- Modules 01–04 completed (workflow, providers and resources, variables and outputs)
- OpenTofu 1.13 installed (Module 02)
- `jq` installed (optional, used to inspect JSON)

The worked example for this module is in [`examples/`](examples/), and the refactoring lab is in [`examples/refactoring/`](examples/refactoring/). See [`examples/README.md`](examples/README.md).

[↑ Back to TOC](#table-of-contents)

---

## What is State and Why It Exists

### The Core Problem

OpenTofu manages infrastructure declaratively. You describe the desired end state, and OpenTofu figures out what changes to make. But to figure out what changes are needed, OpenTofu must know:

1. What resources it currently manages
2. What their current attribute values are
3. What the relationship is between HCL resource addresses and real-world resource IDs

The **state file** (`terraform.tfstate`) is the answer to all three questions. It is a JSON document that maps every resource instance address (e.g. `local_file.manifest`) to its real-world attributes (e.g. `filename = "output/dev/manifest.json"`, `id = "79a1fd72..."`).

### Why Not Always Query the Provider?

A common question: why not just query the provider on every run instead of maintaining state?

| Reason | Explanation |
|---|---|
| **Identity** | Many APIs have no way to find "the server that `aws_instance.web` created" without its ID. State records which HCL address owns which real object |
| **Performance** | Refresh reads each known object by ID; without state OpenTofu would have to search whole accounts |
| **Deletions** | When you remove a block from HCL, only state tells OpenTofu that a real object must be destroyed |
| **Metadata** | State stores data that providers do not expose: dependencies, schema version, private provider data |

### What State Tracks

For each managed resource instance, state records:
- The **resource address** (`local_file.config["config-01"]`)
- The **provider** that manages it (`registry.opentofu.org/hashicorp/local`)
- The **schema version** of the resource type
- All **attribute values** (both input arguments and computed attributes)
- The **dependencies**: which other resources it depended on when it was last applied
- Which attributes are **sensitive**

> **Security note:** state contains every attribute in plaintext, including passwords and keys, even when the value is marked `sensitive` in HCL. Protect state like a secret: restrict access to the backend, never commit it to Git, and consider state encryption (OpenTofu 1.7+; see [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md)). Ephemeral values (OpenTofu 1.11+, [Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#ephemeral-values-and-write-only-attributes)) are never written to state at all.

[↑ Back to TOC](#table-of-contents)

---

## State File Internals

The state file is a JSON document. Understanding its structure helps you diagnose problems and perform safe state surgery. Everything below is real output from applying this module's example with OpenTofu 1.13.12.

### Top-Level Structure

```bash
jq '{version, terraform_version, serial, lineage}' terraform.tfstate
```

```json
{
  "version": 4,
  "terraform_version": "1.13.12",
  "serial": 1,
  "lineage": "468d256f-5946-e790-b86c-a42e448b09e9"
}
```

| Field | Purpose |
|---|---|
| `version` | State file format version (4 for all current OpenTofu releases) |
| `terraform_version` | OpenTofu version that last wrote this state (the key name is kept for compatibility) |
| `serial` | Integer that increases each time a changed state is written |
| `lineage` | UUID created with the state; identifies "this" state across its history |
| `outputs` | Current values of all root module outputs |
| `resources` | Array of all managed resources and data sources, each with its instances |
| `check_results` | Results of `check` blocks and conditions from the last run |

### Resource Instance Structure

```bash
jq '.resources[] | select(.type=="local_file" and .name=="manifest")' terraform.tfstate
```

```json
{
  "mode": "managed",
  "type": "local_file",
  "name": "manifest",
  "provider": "provider[\"registry.opentofu.org/hashicorp/local\"]",
  "instances": [
    {
      "schema_version": 0,
      "attributes": {
        "content": "{\"configs\":[\"config-01\",\"config-02\",\"config-03\"],\"count\":3,\"project_id\":\"fe099ccdeb5d8f61\"}",
        "content_base64": null,
        "content_md5": "f81b9133ce6b877f7de2412fd658fcc2",
        "content_sha1": "79a1fd7291da56ffd807891314d5ca47c0fe5ed6",
        "directory_permission": "0777",
        "file_permission": "0644",
        "filename": "output/dev/manifest.json",
        "id": "79a1fd7291da56ffd807891314d5ca47c0fe5ed6",
        "sensitive_content": null,
        "source": null
      },
      "sensitive_attributes": [
        [{ "type": "get_attr", "value": "sensitive_content" }]
      ],
      "dependencies": [
        "random_id.project"
      ]
    }
  ]
}
```

(A few `content_*` hash attributes are trimmed for space.)

| Field | Meaning |
|---|---|
| `mode` | `"managed"` (resources) or `"data"` (data sources) |
| `schema_version` | Provider schema version for this resource type; used to upgrade state when the provider changes its schema |
| `attributes` | All attribute values — both arguments you set AND computed values |
| `sensitive_attributes` | Paths of attributes marked sensitive (the values themselves are still in plaintext) |
| `dependencies` | Resource addresses this instance depended on; used to order destroys even after the HCL is gone |
| `index_key` | (Not shown) The `count` index or `for_each` key of the instance |

> **Under the hood:** the `id` attribute is the resource's primary identifier in the real world. For `local_file` it is the SHA-1 of the content. For cloud resources it would be an instance ID or ARN. Refresh uses it to read the object.

### The `serial` and `lineage` Fields

The **serial** increases every time OpenTofu writes a state that differs from the previous one. An `apply` with no changes does not write a new serial.

The serial does **not** stop two people from applying at the same time — that is the job of [state locking](#state-locking). Serial and lineage are consistency checks used when a state is written over another one, most visibly by `tofu state push`:

- **lineage** must match: OpenTofu refuses to push a state from a different lineage (an unrelated configuration).
- **serial** must not go backwards: pushing a state with a lower serial than the stored one is refused, because it would roll back history.

`tofu state push -force` skips both checks. Use it only to restore a known-good backup.

[↑ Back to TOC](#table-of-contents)

---

## The Plan/Refresh Cycle in Detail

```mermaid
flowchart LR
    S[(State file)] --> R[Refresh:<br/>provider ReadResource<br/>per instance]
    R --> M[In-memory<br/>refreshed state]
    C[HCL configuration] --> D[Diff:<br/>provider PlanResourceChange]
    M --> D
    D --> P[Plan:<br/>create / update / replace / destroy]
    P -->|tofu apply| A[Apply:<br/>provider ApplyResourceChange]
    A --> S
```

### Phase 1: Refresh

OpenTofu asks the provider to read every resource instance in state (`ReadResource`). The results update an **in-memory** copy of the state. The state file is written only by an apply (including `tofu apply -refresh-only`).

**Controlling refresh:**

```bash
# Skip the provider read — plan against the state file as-is (faster, may be stale)
tofu plan -refresh=false

# Show only what changed outside OpenTofu; no configuration changes are planned
tofu plan -refresh-only

# Write the refreshed values into state, without changing any real objects
tofu apply -refresh-only
```

### Phase 2: Diff

OpenTofu compares:
- **Desired state** from your HCL configuration
- **Prior state** after refresh

For each resource instance the provider decides one of:
- **No change** — desired matches actual
- **Update in place** (`~`) — the provider can change it without recreating
- **Replace** (`-/+` or `+/-`) — an attribute the provider marks **RequiresReplace** changed; destroy and recreate (`+/-` with `create_before_destroy`)
- **Create** (`+`) — in HCL but not in state
- **Destroy** (`-`) — in state but not in HCL
- **Read** (`<=`) — a data source that must be read during apply
- **Forget** (`.`) — removed from state without destroying (a `removed` block)

### Phase 3: Plan Output

Real output after adding `-replace=terraform_data.checkpoint` (see [Forcing Replacement](#forcing-replacement)):

```
OpenTofu will perform the following actions:

  # terraform_data.checkpoint will be replaced, as requested
-/+ resource "terraform_data" "checkpoint" {
      ~ id               = "74e8b220-b762-1b3c-1346-f4d8dd43977a" -> (known after apply)
        # (1 unchanged attribute hidden)
    }

Plan: 1 to add, 0 to change, 1 to destroy.
```

### `tofu show` and Machine-Readable Plans

```bash
# Human-readable view of the current state
tofu show

# Save a plan, then inspect it
tofu plan -out=tfplan
tofu show tfplan
tofu show -json tfplan > plan.json

# List the addresses that will be created
jq -r '.resource_changes[] | select(.change.actions | index("create")) | .address' plan.json
```

> A saved plan contains every value in plaintext, including sensitive ones. Treat `tfplan` files like state.

[↑ Back to TOC](#table-of-contents)

---

## Where State Lives: Backends in Brief

A **backend** decides where state is stored and how it is locked. Without a `backend` block, OpenTofu uses the **local** backend: `terraform.tfstate` in the working directory (or `terraform.tfstate.d/<workspace>/` for non-default workspaces).

```hcl
terraform {
  backend "local" {
    path = "terraform.tfstate" # optional; this is the default
  }
}
```

The local backend is fine for learning and single-person experiments. Teams need a **remote** backend so that everyone reads the same state and locks it. A modern S3 example, using S3-native locking (`use_lockfile`, OpenTofu 1.10+) instead of a DynamoDB table:

```hcl
terraform {
  backend "s3" {
    bucket       = "my-tofu-state"
    key          = "env/prod/terraform.tfstate"
    region       = "eu-west-1"
    use_lockfile = true
    encrypt      = true
  }
}
```

Backend types, migration with `tofu init -migrate-state`, partial configuration, workspaces, `terraform_remote_state` and state encryption are all covered in **[Module 09 — Backends and Remote State](../09-backends-and-remote-state/09-backends-and-remote-state.md)**.

[↑ Back to TOC](#table-of-contents)

---

## State Locking

State locking prevents two operations from writing the same state at the same time.

### How Locking Works

1. Before an operation that may write state (`plan`, `apply`, `destroy`, `import`, `state mv/rm/push`, `refresh`), OpenTofu acquires a lock from the backend.
2. The lock is released when the operation ends, whether it succeeded or failed.
3. If another process holds the lock, OpenTofu **fails immediately** by default (`-lock-timeout` defaults to `0s`):

   ```
   Error: Error acquiring the state lock

   Lock Info:
     ID:        a1b2c3d4-...
     Path:      terraform.tfstate
     Operation: OperationTypeApply
     Who:       user@hostname
     Created:   2026-03-02 10:00:00.000000000 +0000 UTC
   ```

Read-only commands such as `tofu state list`, `tofu state show`, `tofu show` and `tofu output` do not take a lock.

The local backend locks with an OS-level file lock on the state file, plus a `.terraform.tfstate.lock.info` file describing who holds it. Remote backends use their own mechanism (an S3 lock object with `use_lockfile`, GCS lock objects, Azure blob leases, and so on).

### Lock Timeout

```bash
# Retry for up to 5 minutes before failing
tofu apply -lock-timeout=5m

# Disable locking entirely (dangerous — only when you are certain nothing else runs)
tofu apply -lock=false
```

### Force-Unlock

If a process crashed without releasing the lock, you can release it by ID:

```bash
# The lock ID is in the error message
tofu force-unlock a1b2c3d4-e5f6-7890-abcd-ef1234567890
```

> **Warning:** only force-unlock when you are **certain** no other process is still running. Force-unlocking during an apply can corrupt state.

[↑ Back to TOC](#table-of-contents)

---

## State Operations

The `tofu state` subcommands give you direct control over state. Every command that writes state first saves a backup next to the local state file (`terraform.tfstate.<timestamp>.backup`); a normal apply keeps the previous version as `terraform.tfstate.backup`. Use `-backup=PATH` to choose another backup path, or `-backup=-` to disable it (not recommended).

All outputs below are real, from the module's example.

### `tofu state list` — List Resources

```bash
tofu state list
```

```
local_file.config["config-01"]
local_file.config["config-02"]
local_file.config["config-03"]
local_file.manifest
random_id.project
terraform_data.checkpoint
```

`state list` filters by **address prefix**, not by glob. Passing a resource address lists all of its instances:

```bash
tofu state list local_file.config
```

```
local_file.config["config-01"]
local_file.config["config-02"]
local_file.config["config-03"]
```

A glob such as `'local_file.*'` is an error ("Splat expressions (.*) may not be used here"). Use `-id=ID` to find an instance by its real-world ID.

### `tofu state show` — Inspect a Resource

```bash
tofu state show random_id.project
```

```
# random_id.project:
resource "random_id" "project" {
    b64_std     = "/gmczetdj2E="
    b64_url     = "_gmczetdj2E"
    byte_length = 8
    dec         = "18305334568655097697"
    hex         = "fe099ccdeb5d8f61"
    id          = "_gmczetdj2E"
    keepers     = {
        "environment" = "dev"
        "project"     = "state-demo"
    }
}
```

For instances, quote the address: `tofu state show 'local_file.config["config-01"]'`.

### `tofu state mv` — Change an Address in State

`state mv` changes the address under which an object is stored. It does **not** change your HCL — you must rename the block too, otherwise the next plan destroys and recreates:

```bash
tofu state mv local_file.manifest local_file.summary
```

```
Move "local_file.manifest" to "local_file.summary"
Successfully moved 1 object(s).
```

Without renaming the block in HCL, the next plan shows:

```
  # local_file.manifest will be created
  # local_file.summary will be destroyed
  # (because local_file.summary is not in configuration)
Plan: 1 to add, 0 to change, 1 to destroy.
```

Other uses:

```bash
# Move a resource into a module
tofu state mv local_file.config module.files.local_file.config

# Move one for_each instance to a new key
tofu state mv 'local_file.config["config-01"]' 'local_file.config["primary"]'
```

> **Prefer `moved` blocks** for anything that goes through code review. They are declarative, version-controlled, shown in the plan, and applied for everyone who uses the configuration. See [The moved Block](#the-moved-block).

### `tofu state rm` — Forget a Resource (Without Destroying)

Removes objects from state without touching the real objects. One address removes **every** instance of a `count`/`for_each` resource:

```bash
tofu state rm local_file.config
```

```
Removed local_file.config["config-01"]
Removed local_file.config["config-02"]
Removed local_file.config["config-03"]
Successfully removed 3 resource instance(s).
```

If the block is still in HCL, the next plan wants to create them again — the files are on disk but OpenTofu no longer knows about them. Use `-dry-run` to see what would be removed. The declarative alternative is the [`removed` block](#the-removed-block).

### `tofu state pull` / `tofu state push`

```bash
# Print the current state (local or remote) as JSON
tofu state pull > backup.tfstate

# Overwrite the stored state with a local file (dangerous)
tofu state push backup.tfstate

# Skip the lineage and serial safety checks (restore only!)
tofu state push -force backup.tfstate
```

> **Danger:** `tofu state push` replaces the stored state. Back up first, and check `lineage` and `serial` before pushing.

### `tofu state replace-provider`

Changes the provider recorded for resources, for example after a provider moved to a new namespace or when mirroring providers under another hostname:

```bash
tofu state replace-provider registry.terraform.io/hashicorp/aws registry.opentofu.org/hashicorp/aws
```

### Imperative `tofu import`

`tofu import ADDRESS ID` adopts a single existing object into state. It needs the resource block to exist already and writes state immediately, without a plan. Prefer the [`import` block](#the-import-block), which is planned and reviewable. Not every resource type supports import: `local_file` and `random_pet` do not, for example (`Error: Resource Import Not Implemented`).

[↑ Back to TOC](#table-of-contents)

---

## Refactoring Without Destroying: moved, removed and import

Code changes shape over time: resources get renamed, wrapped in `for_each`, moved into modules, handed over to other teams, or created by hand and adopted later. Three blocks let you describe those state changes **in code**, so they go through `tofu plan` and code review like everything else.

| Block | Since | Purpose | Replaces |
|---|---|---|---|
| `moved` | 1.6 (inherited from Terraform 1.1) | Rename / re-address an object | `tofu state mv` |
| `removed` | 1.7 (`lifecycle` and provisioners inside it: 1.10) | Stop managing an object; keep it or destroy it | `tofu state rm` |
| `import` | 1.6 (inherited from Terraform 1.5); `for_each`: 1.7 | Adopt an existing object | `tofu import` |

### The moved Block

```hcl
resource "random_pet" "web" { # was: random_pet.server
  length = 2
}

moved {
  from = random_pet.server
  to   = random_pet.web
}
```

Common moves:

```hcl
# Bring an existing single resource under for_each
moved {
  from = local_file.readme
  to   = local_file.docs["readme"]
}

# Move into a module
moved {
  from = local_file.config
  to   = module.files.local_file.config
}

# count → for_each, instance by instance
moved {
  from = local_file.note[0]
  to   = local_file.note["first"]
}
```

Since OpenTofu 1.10 `moved` can also move between **different resource types** when the target provider supports it (for example, a provider that renamed a resource type). Keep `moved` blocks in the code for as long as anyone might still apply an older state; deleting a `moved` block later is safe once every state has been updated. More advanced cases (modules, chains of moves) are in [Module 12](../12-advanced-patterns/12-advanced-patterns.md).

### The removed Block

`removed` tells OpenTofu to stop managing an object whose block you deleted, **without destroying it**. That is the default; writing `lifecycle { destroy = false }` makes the intent explicit for reviewers. (Simply deleting the resource block, without a `removed` block, destroys the object.)

```hcl
# The resource "local_file" "handover" block has been deleted.
removed {
  from = local_file.handover

  lifecycle {
    destroy = false
  }
}
```

The plan shows the new **forget** action:

```
  # local_file.handover will be removed from the OpenTofu state but will not be destroyed
  . resource "local_file" "handover" {
    ...
    filename             = "./output/handover.txt"
    id                   = "61414237287a21f273cba567a07cc164d95d4fc3"
}

Plan: 1 to import, 0 to add, 0 to change, 0 to destroy, 1 to forget.
```

```
Warning: Resource will be removed from the state

After this plan is applied, the resource local_file.handover will not be
managed anymore by OpenTofu.
```

Verified with OpenTofu 1.13.12: a `removed` block with no `lifecycle` block plans the same `. forget` action.

Notes:
- `from` takes a resource or module address without instance keys; it covers all instances.
- Since 1.10 a `removed` block can contain a `lifecycle` block and provisioners. `lifecycle { destroy = true }` destroys the remaining object instead of forgetting it, and a destroy-time provisioner (`when = destroy`) can run cleanup first.
- OpenTofu 1.12 added `destroy = false` for **resource** `lifecycle` blocks too ([Module 03](../03-providers-and-resources/03-providers-and-resources.md#lifecycle-meta-argument)): the object is then forgotten instead of destroyed whenever OpenTofu would otherwise destroy it.

### The import Block

An `import` block adopts an existing object during a normal plan/apply. The object then belongs to the resource block named in `to`:

```hcl
import {
  to = random_id.build
  id = "p-9hUg" # the provider-specific ID (for random_id: base64url of the bytes)
}

resource "random_id" "build" {
  byte_length = 4
}
```

```
  # random_id.build will be imported
  # (imported from "p-9hUg")
    resource "random_id" "build" {
        b64_std     = "p+9hUg=="
        b64_url     = "p-9hUg"
        byte_length = 4
        dec         = "2817483090"
        hex         = "a7ef6152"
        id          = "p-9hUg"
    }
```

**Import with `for_each` (1.7+)** adopts many objects at once:

```hcl
import {
  for_each = { blue = "dGVzdA", green = "Z3JlZW4" }
  to       = random_id.pool[each.key]
  id       = each.value
}

resource "random_id" "pool" {
  for_each    = toset(["blue", "green"])
  byte_length = 4
}
```

Here `"Z3JlZW4"` decodes to five bytes ("green"), but the config says `byte_length = 4`. The plan shows the mismatch instead of silently accepting it:

```
  # random_id.pool["green"] must be replaced
  # (imported from "Z3JlZW4")
  # Warning: this will destroy the imported resource
-/+ resource "random_id" "pool" {
      ~ byte_length = 5 -> 4 # forces replacement
```

Always read an import plan carefully: an imported object must match its configuration, or OpenTofu will change or even replace it.

**Generating configuration.** If you do not have a resource block yet, let OpenTofu write one:

```bash
tofu plan -generate-config-out=generated.tf
```

```
  # random_string.legacy will be imported
  # (config will be generated)
  # (imported from "abcdefgh")
```

`generated.tf` then contains:

```hcl
# __generated__ by OpenTofu
# Please review these resources and move them into your main configuration files.

# __generated__ by OpenTofu from "abcdefgh"
resource "random_string" "legacy" {
  keepers          = null
  length           = 8
  lower            = true
  min_lower        = 0
  min_numeric      = 0
  min_special      = 0
  min_upper        = 0
  numeric          = true
  override_special = null
  special          = true
  upper            = true
}
```

Review and tidy the generated code, move it into your files, and keep or delete the `import` block once applied (it is a no-op afterwards).

> **Which resources can be imported?** It depends on the provider. In the providers used by this course, `random_id`, `random_integer`, `random_string`, `random_password` and `random_uuid` support import; `random_pet` and `local_file` do not. The registry docs for each resource list the expected ID format.

### The Refactoring Lab

[`examples/refactoring/`](examples/refactoring/) contains a `before/` and an `after/` configuration. `after/` renames two resources, forgets one and imports one:

```mermaid
flowchart LR
    subgraph before/
        B1[random_pet.server]
        B2[local_file.readme]
        B3[local_file.handover]
    end
    subgraph after/
        A1[random_pet.web]
        A2["local_file.docs[&quot;readme&quot;]"]
        A3[random_id.build]
    end
    B1 -- moved --> A1
    B2 -- moved --> A2
    B3 -. "removed (destroy = false)" .-> X[file kept on disk,<br/>no longer managed]
    I[existing ID p-9hUg] -- import --> A3
```

```bash
cd examples/refactoring/before
tofu init && tofu apply -auto-approve

cd ../after
cp ../before/terraform.tfstate .     # pretend this is the same working directory
cp -r ../before/output .
tofu init
tofu plan
```

Real plan output (some attributes trimmed):

```
OpenTofu used the selected providers to generate the following execution
plan. Resource actions are indicated with the following symbols:
  . forget

OpenTofu will perform the following actions:

  # local_file.readme has moved to local_file.docs["readme"]
    resource "local_file" "docs" {
        id                   = "095bfbbea43c2cb9f0192be652280642f6ee4043"
        # (10 unchanged attributes hidden)
    }

  # local_file.handover will be removed from the OpenTofu state but will not be destroyed
  . resource "local_file" "handover" {
    ...
}

  # random_id.build will be imported
  # (imported from "p-9hUg")
    resource "random_id" "build" { ... }

  # random_pet.server has moved to random_pet.web
    resource "random_pet" "web" {
        id        = "easy-alpaca"
        # (2 unchanged attributes hidden)
    }

Plan: 1 to import, 0 to add, 0 to change, 0 to destroy, 1 to forget.
```

After `tofu apply`: `Apply complete! Resources: 1 imported, 0 added, 0 changed, 0 destroyed, 1 forgotten.` `tofu state list` shows only `local_file.docs["readme"]`, `random_id.build` and `random_pet.web`, and both files are still in `output/`. Nothing was destroyed.

> If you skip copying `output/`, the plan also shows `local_file.docs["readme"]` "will be created (moved from local_file.readme)": the `local_file` provider sees the missing file as drift.

[↑ Back to TOC](#table-of-contents)

---

## Forcing Replacement

Sometimes an object is broken in a way OpenTofu cannot see (a corrupted VM, a file someone emptied by hand) and you want it recreated. Use `-replace`:

```bash
tofu plan  -replace=terraform_data.checkpoint
tofu apply -replace=terraform_data.checkpoint
```

```
  # terraform_data.checkpoint will be replaced, as requested
-/+ resource "terraform_data" "checkpoint" {
```

`-replace` can be repeated and works with instance addresses (`-replace='local_file.config["config-01"]'`).

**`tofu taint` is deprecated.** It marks an object as tainted *in state immediately*, so the next plan by anyone replaces it:

```
Resource instance terraform_data.checkpoint has been marked as tainted.
  # terraform_data.checkpoint is tainted, so it must be replaced
```

The OpenTofu docs recommend `-replace` instead: it shows the replacement in the plan before anything changes, and nothing is written until you approve. `tofu untaint` reverses a taint. OpenTofu also taints objects automatically when a creation-time provisioner fails ([Module 03](../03-providers-and-resources/03-providers-and-resources.md#provisioners)).

Declarative ways to replace things are covered in Module 03: `replace_triggered_by` in `lifecycle`, and `terraform_data` with `triggers_replace`.

[↑ Back to TOC](#table-of-contents)

---

## Targeting and Excluding Resources

`-target` limits a plan to the given resources **and everything they depend on**. `-exclude` (OpenTofu 1.9+) does the opposite: plan everything **except** the given resources and anything that depends on them.

```bash
# Only one for_each instance (note the string key; [0] is for count)
tofu plan -target='local_file.config["config-01"]'

# Everything except the checkpoint
tofu plan -exclude=terraform_data.checkpoint

# Many addresses from a file, one per line (OpenTofu 1.10+)
tofu plan -target-file=targets.txt
tofu plan -exclude-file=excludes.txt
```

Every targeted plan prints a warning (real output):

```
Warning: Resource targeting is in effect

You are creating a plan with either the -target option or the -exclude
option, which means that the result of this plan may not represent all of the
changes requested by the current configuration.

The -target and -exclude options are not for routine use, and are provided
only for exceptional situations such as recovering from errors or mistakes,
or when OpenTofu specifically suggests to use it as part of an error message.
```

Caveats:
- A target that matches nothing is **not** an error: `-target='local_file.config[0]'` on a `for_each` resource silently plans nothing.
- Targeted applies leave the rest of the configuration out of date. Always run a full `tofu plan` afterwards.
- If you target things routinely, your configuration is probably too big: split it into smaller root modules ([Module 12](../12-advanced-patterns/12-advanced-patterns.md)).

[↑ Back to TOC](#table-of-contents)

---

## State Drift

**Drift** is a difference between the real world and what OpenTofu recorded in state.

### Common Causes of Drift

| Cause | Example |
|---|---|
| Manual changes | Someone edits or deletes a file that OpenTofu manages |
| Other automation | Another script modifies the same resource |
| Provider-side changes | The platform changes an attribute (auto-scaling, defaults) |
| Out-of-band replacement | The object is deleted and recreated outside OpenTofu |

### Detecting Drift

Apply the module example, then change a managed file behind OpenTofu's back:

```bash
echo tampered > output/dev/manifest.json
tofu plan -refresh-only
```

Real output (hash attributes trimmed):

```
Note: Objects have changed outside of OpenTofu

OpenTofu detected the following changes made outside of OpenTofu since the
last "tofu apply" which may have affected this plan:

  # local_file.manifest has been deleted
  - resource "local_file" "manifest" {
      - content              = jsonencode(
            {
              - configs    = [
                  - "config-01",
                  - "config-02",
                  - "config-03",
                ]
              - count      = 3
              - project_id = "4fae0a22be7dcc8d"
            }
        ) -> null
      ...

This is a refresh-only plan, so OpenTofu will not take any actions to undo
these. If you were expecting these changes then you can apply this plan to
record the updated values in the OpenTofu state without changing any remote
objects.
```

Why "deleted" and not "changed"? The `local_file` provider identifies a file by the hash of its expected content. When the content on disk no longer matches, the provider reports the object as gone. Other resource types (most cloud resources) show drift as an in-place `~` change instead. A normal `tofu plan` therefore proposes:

```
  # local_file.manifest will be created
Plan: 1 to add, 0 to change, 0 to destroy.
```

### Remediating Drift

```mermaid
flowchart TD
    D[Drift detected by<br/>tofu plan -refresh-only] --> Q{Was the external<br/>change intended?}
    Q -->|No| R[Reconcile:<br/>tofu apply<br/>restores the configuration]
    Q -->|Yes| U[Update the HCL to match,<br/>then tofu plan shows no changes]
    Q -->|Yes, but keep HCL as is<br/>for now| A[Accept:<br/>tofu apply -refresh-only<br/>records reality in state]
    R --> V[tofu plan: No changes]
    U --> V
    A --> N[Next normal plan may still<br/>propose changes back to HCL]
```

**Reconcile** (undo the external change):

```bash
tofu apply
```

**Accept** (record reality in state, change nothing):

```bash
tofu apply -refresh-only
```

Accepting only updates state. If the HCL still describes the old value, the next normal plan proposes to change it back — so if the change was intended, update the HCL too. To stop OpenTofu fighting over attributes that another system owns, use `lifecycle { ignore_changes = [...] }` ([Module 03](../03-providers-and-resources/03-providers-and-resources.md#lifecycle-meta-argument)).

For regular drift detection, run `tofu plan -detailed-exitcode` on a schedule (exit code 2 means changes are pending) — see [Module 10](../10-cicd-integration/10-cicd-integration.md).

[↑ Back to TOC](#table-of-contents)

---

## State Surgery

State surgery means changing state directly, outside normal plan/apply. Prefer `moved`, `removed` and `import` blocks whenever possible; they are reviewable and repeatable.

### Pre-Surgery Checklist

```bash
# 1. Back up state
tofu state pull > "state-backup-$(date +%Y-%m-%d_%H%M%S).tfstate"

# 2. Verify the backup is valid JSON with the serial and lineage you expect
jq '{serial, lineage}' state-backup-*.tfstate

# 3. Make sure nobody else runs tofu against this state (talk to your team,
#    pause CI pipelines). Note: tofu state list does NOT take a lock, so it
#    cannot tell you whether the state is locked.

# 4. After surgery: tofu plan must show no unexpected changes
```

### Manual State File Editing

Only as a last resort (for example to fix a corrupted resource entry):

```bash
tofu state pull > edit-me.tfstate
# Edit the JSON carefully, then increase "serial" by 1
# (push refuses a serial that is not newer than the stored one)
tofu state push edit-me.tfstate
tofu plan   # should show no unexpected changes
```

### Encrypted State

If the state is encrypted (OpenTofu 1.7+), `tofu state pull` prints the decrypted state and `tofu state push` encrypts it again, as long as the encryption configuration is available. Encryption setup is in [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md); key rotation and threat models are in [Module 15](../15-security-and-policy/15-security-and-policy.md).

### Splitting a Large State

When one state grows to hundreds of resources, plans get slow and the blast radius grows. Splitting a configuration into several root modules (each with its own state) uses `removed` blocks in the old root and `import` blocks in the new one. See [Module 12](../12-advanced-patterns/12-advanced-patterns.md).

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/).

### Exercise 1 — Easy: Inspect the State File

1. `cd examples/` (this module's example) and run `tofu init && tofu apply`
2. Run `tofu state list` — record all resource addresses. Then run `tofu state list local_file.config`
3. Run `tofu state show` on `random_id.project` and on `'local_file.config["config-01"]'` — identify the `id` and any computed attributes
4. Open `terraform.tfstate` and find:
   - The `serial` number
   - The `lineage` UUID
   - The `dependencies` array of `local_file.manifest`
5. Run `tofu apply` again with no changes — does the serial increase?
6. Apply with `-var resource_count=4` — does the serial increase now?
7. Clean up with `tofu destroy`

---

### Exercise 2 — Medium: Rename Without Destroying

1. In this module's `examples/`, apply the configuration
2. Rename `resource "local_file" "manifest"` to `resource "local_file" "summary"` in `main.tf` (update the reference in `outputs.tf` and in `terraform_data.checkpoint`)
3. Run `tofu plan` — what does OpenTofu want to do?
4. Fix it **with the CLI**: `tofu state mv local_file.manifest local_file.summary`, then `tofu plan` — confirm `No changes`
5. Move it back with `tofu state mv` and revert the rename. Now fix the same rename **with a `moved` block** instead, and run `tofu plan` — what does the plan show?
6. Wrap `random_id.project` in `for_each = toset(["main"])` and write the `moved` block that avoids recreating it
7. Explain in two or three sentences: when would you use `state mv`, and when a `moved` block?

---

### Exercise 3 — Hard: Drift Detection and Remediation Runbook

1. Apply this module's example
2. **Simulate drift**: delete `output/dev/config-02.json` and append a line to `output/dev/manifest.json`
3. Run `tofu plan -refresh-only` — which resources are reported, and how?
4. Write a **drift remediation runbook** that covers:
   - How to identify which resources have drifted
   - A decision flowchart (Mermaid) for accept vs reconcile
   - The exact commands for each case
   - How to record the drift event for audit purposes
   - How to prevent the same drift recurring (access controls, `ignore_changes`, scheduled `plan -detailed-exitcode`)
5. Perform both remediations (reconcile with `tofu apply`; accept with `tofu apply -refresh-only` followed by `tofu plan`) and explain the result of each

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. Does the `serial` field prevent two engineers from running `tofu apply` at the same time?
   <details><summary>Answer</summary>No. State <strong>locking</strong> does that. The serial (together with the lineage) protects against writing an older or unrelated state over the current one, for example with <code>tofu state push</code>.</details>

2. You ran `tofu state mv local_file.a local_file.b` but did not change the HCL. What will the next plan do?
   <details><summary>Answer</summary>Destroy <code>local_file.b</code> (it is in state but not in configuration) and create <code>local_file.a</code> (in configuration but not in state). Always rename the block too — or use a <code>moved</code> block instead.</details>

3. What is the difference between deleting a resource block and adding a `removed` block with `lifecycle { destroy = false }`?
   <details><summary>Answer</summary>Deleting the block alone makes OpenTofu destroy the real object. The <code>removed</code> block only removes it from state (the "forget" action) and leaves the real object untouched. Forgetting is the default for <code>removed</code>; <code>destroy = false</code> just states it explicitly (and <code>destroy = true</code> would destroy instead).</details>

4. How do you list every instance of `local_file.config` in state?
   <details><summary>Answer</summary><code>tofu state list local_file.config</code> — <code>state list</code> matches address prefixes. Globs such as <code>'local_file.*'</code> are rejected.</details>

5. Why is `-replace` preferred over `tofu taint`?
   <details><summary>Answer</summary><code>taint</code> writes to state immediately and affects the next plan of anyone using that state. <code>-replace</code> shows the replacement in the plan and only changes anything when you apply that plan. <code>taint</code> is deprecated in the docs.</details>

6. Your `-target='local_file.config[0]'` plan shows no changes, although you expected one. Why?
   <details><summary>Answer</summary><code>local_file.config</code> uses <code>for_each</code>, so its instances have string keys such as <code>["config-01"]</code>. A target that matches nothing is not an error; OpenTofu simply plans nothing (and prints the targeting warning).</details>

7. You edited a managed file by hand. `tofu plan -refresh-only` reports the `local_file` as deleted. You run `tofu apply -refresh-only`. What does the next normal `tofu plan` show?
   <details><summary>Answer</summary>It plans to create the file again: accepting drift only updated state (the object is now gone from state), while the configuration still declares the file.</details>

8. What does `tofu plan -generate-config-out=generated.tf` do, and what must you check afterwards?
   <details><summary>Answer</summary>For every <code>import</code> block whose target has no resource block, it writes a generated resource block into <code>generated.tf</code>. You must review the generated arguments, tidy them (remove <code>null</code> defaults, add references) and make sure the next plan shows no unwanted changes before applying.</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu State Documentation](https://opentofu.org/docs/language/state/) — Official state reference
- [tofu state subcommands](https://opentofu.org/docs/cli/commands/state/) — CLI reference for all state operations
- [Refactoring with moved blocks](https://opentofu.org/docs/language/modules/develop/refactoring/) — `moved` in depth
- [The removed block](https://opentofu.org/docs/language/resources/syntax/#removing-resources) — Removing resources from state
- [Import](https://opentofu.org/docs/language/import/) — `import` blocks and config generation
- [Resource targeting](https://opentofu.org/docs/cli/state/resource-addressing/) — Resource address syntax
- [Sensitive Data in State](https://opentofu.org/docs/language/state/sensitive-data/) — State and secrets
- [State and plan encryption](https://opentofu.org/docs/language/state/encryption/) — Encrypting state (1.7+)
- [JSON Output Format](https://opentofu.org/docs/internals/json-output-format/) — Format of `tofu show -json`

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| State purpose | Maps HCL addresses to real-world objects and their attributes |
| Secrets in state | All attributes are stored in plaintext; protect or encrypt state |
| `serial` / `lineage` | Protect against overwriting newer or unrelated state; they are not a lock |
| Refresh | Reads real objects into an in-memory state before every plan |
| `-refresh-only` | Show (plan) or record (apply) drift without configuration changes |
| Backends | Local by default; remote backends and `use_lockfile` in Module 09 |
| Locking | Prevents concurrent writes; `-lock-timeout` defaults to 0s; force-unlock with care |
| `state list` | Filters by address prefix, not globs |
| `state mv` / `state rm` | Imperative; change state only, not HCL. `rm` of a resource removes all instances |
| `moved` | Declarative rename; shown in the plan |
| `removed` | Declarative forget (the default); `lifecycle { destroy = true }` destroys instead |
| `import` | Declarative adopt; `for_each` (1.7+) and `-generate-config-out` |
| `-replace` | Forces a replacement through the plan; `taint` is deprecated |
| `-target` / `-exclude` | For exceptional situations only; always follow with a full plan |
| Drift | Detect with `plan -refresh-only`; reconcile with `apply` or accept with `apply -refresh-only` |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 06 — Modules](../06-modules/06-modules.md)**

Build reusable, versioned modules. Master module sources, composition patterns, and `for_each` on modules.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
