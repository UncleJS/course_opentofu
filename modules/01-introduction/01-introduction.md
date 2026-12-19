# Module 01 — Introduction to OpenTofu

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-01-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Beginner-green)](.)
[![Time](https://img.shields.io/badge/Time-45%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
  - [Learning Objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [What is Infrastructure as Code?](#what-is-infrastructure-as-code)
  - [The Problem IaC Solves](#the-problem-iac-solves)
  - [Mutable vs Immutable Infrastructure](#mutable-vs-immutable-infrastructure)
  - [Declarative vs Imperative](#declarative-vs-imperative)
  - [IaC Tool Landscape](#iac-tool-landscape)
- [OpenTofu vs Terraform — The Full Story](#opentofu-vs-terraform--the-full-story)
  - [The Licence Change](#the-licence-change)
  - [The Fork](#the-fork)
  - [Timeline](#timeline)
  - [Feature Parity and Divergence](#feature-parity-and-divergence)
  - [When to Choose OpenTofu](#when-to-choose-opentofu)
- [How OpenTofu Works Internally](#how-opentofu-works-internally)
  - [The Provider Protocol (gRPC)](#the-provider-protocol-grpc)
  - [The Dependency Graph (DAG)](#the-dependency-graph-dag)
  - [Plan Phases](#plan-phases)
  - [Apply Phases](#apply-phases)
- [The Core Workflow](#the-core-workflow)
  - [`tofu init`](#tofu-init)
  - [`tofu plan`](#tofu-plan)
  - [`tofu apply`](#tofu-apply)
  - [`tofu destroy`](#tofu-destroy)
  - [The Everyday Loop](#the-everyday-loop)
- [HCL Primer](#hcl-primer)
  - [File Structure](#file-structure)
  - [Block Types](#block-types)
  - [Types](#types)
  - [String Interpolation](#string-interpolation)
  - [Comments](#comments)
  - [`.tf` vs `.tofu` Extensions](#tf-vs-tofu-extensions)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: IaC Anti-Pattern Review](#exercise-1--easy-iac-anti-pattern-review)
  - [Exercise 2 — Medium: Draw the Dependency Graph](#exercise-2--medium-draw-the-dependency-graph)
  - [Exercise 3 — Hard: Tool Comparison Research](#exercise-3--hard-tool-comparison-research)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

This module introduces the foundational concepts behind Infrastructure as Code (IaC) and explains what OpenTofu is, why it exists, and how it works under the hood.

The module is mostly conceptual. It forms the mental model you will build on throughout the course. A small runnable example in [`examples/`](examples/README.md) lets you see the dependency graph for yourself once OpenTofu is installed (Module 02 covers installation).

### Learning Objectives

By the end of this module you will be able to:

- Explain the difference between mutable and immutable infrastructure, and between declarative and imperative tools
- Place OpenTofu in the IaC tool landscape
- Describe why OpenTofu was forked from Terraform, how it is governed, and which release added which major feature
- Explain how OpenTofu talks to provider plugins and how it builds and walks a dependency graph (DAG)
- Describe what `refresh`, `plan` and `apply` each do, and which of them change the state file
- Follow the everyday loop `fmt` → `validate` → `plan -out` → `apply <planfile>`, and know why saved plans go stale and must be protected
- Read basic HCL and know how `.tf` and `.tofu` files are loaded

### Prerequisites

- Comfort with a Linux/macOS shell or Windows terminal (running commands, editing text files)
- Basic Git knowledge (clone, commit) — IaC lives in version control
- No prior Terraform or OpenTofu experience is needed
- Optional, for the runnable example: OpenTofu 1.13 or later, installed as shown in [Module 02](../02-installation/02-installation.md)

[↑ Back to TOC](#table-of-contents)

---

## What is Infrastructure as Code?

Infrastructure as Code (IaC) is the practice of managing and provisioning computing infrastructure through machine-readable configuration files rather than through manual processes or interactive configuration tools.

### The Problem IaC Solves

Before IaC, infrastructure was typically managed by:
- Clicking through cloud console UIs (error-prone, not reproducible)
- Running ad-hoc shell scripts (brittle, hard to audit)
- Manually SSHing into servers (no record of changes)

These approaches lead to **snowflake servers** — unique, hand-crafted machines that cannot be reliably reproduced. When they fail, recovery is slow and inconsistent.

IaC solves this by treating infrastructure configuration the same way developers treat application code: version-controlled, reviewed, tested, and deployed in a repeatable pipeline.

### Mutable vs Immutable Infrastructure

| Model | Description | Example |
|---|---|---|
| **Mutable** | Servers are updated in-place over time (patched, reconfigured) | Running `apt upgrade` on a running VM |
| **Immutable** | Servers are never modified; new versions replace old ones | Building a new VM image and swapping it in |

OpenTofu supports both models. Most cloud resources (VMs, databases) can be updated in-place or replaced. The `lifecycle` block gives you control.

### Declarative vs Imperative

| Style | Description | Example |
|---|---|---|
| **Imperative** | You specify the exact steps to reach the desired state | `aws ec2 run-instances ...` then `aws ec2 describe-instances ...` |
| **Declarative** | You specify the desired end state; the tool figures out the steps | `resource "aws_instance" "web" { ... }` |

OpenTofu is **declarative**. You describe what you want; OpenTofu determines what needs to be created, updated, or deleted to achieve it.

### IaC Tool Landscape

| Tool | Style | Language | Scope | Notes |
|---|---|---|---|---|
| **OpenTofu** | Declarative | HCL / JSON | Multi-cloud | Community fork of Terraform, MPL-2.0 |
| **Terraform** | Declarative | HCL / JSON | Multi-cloud | BSL licensed since August 2023 |
| **Pulumi** | Declarative | TypeScript / Python / Go / C# | Multi-cloud | Code-first approach |
| **AWS CloudFormation** | Declarative | YAML / JSON | AWS only | Native AWS, no extra install |
| **AWS CDK** | Imperative + Declarative | TypeScript / Python / Java | AWS only | Generates CloudFormation |
| **Ansible** | Imperative | YAML | Config + infra | Better for config management |
| **Crossplane** | Declarative | YAML (Kubernetes CRDs) | Multi-cloud | K8s-native IaC |

[↑ Back to TOC](#table-of-contents)

---

## OpenTofu vs Terraform — The Full Story

### The Licence Change

On 2023-08-10, HashiCorp changed Terraform's licence from the open-source **Mozilla Public License 2.0 (MPL-2.0)** to the **Business Source License 1.1 (BSL/BUSL)**. Under BSL, commercial use of Terraform by competitors of HashiCorp is restricted.

This alarmed many companies and practitioners who had built businesses, tools, and workflows on top of Terraform's open-source promise.

### The Fork

On 2023-08-15, a group of companies and individuals (including Gruntwork, Spacelift, env0, Scalr, Harness and others) published the **OpenTF manifesto**, asking HashiCorp to return Terraform to an open-source licence. When that did not happen, they forked the last MPL-licensed version of Terraform (1.5.x).

On 2023-09-20, the Linux Foundation announced that the fork, renamed **OpenTofu**, had joined the foundation. This gives it a neutral governance structure independent of any single company. In 2025, OpenTofu was also accepted into the **Cloud Native Computing Foundation (CNCF) as a Sandbox project**, the same home as Kubernetes, containerd and Prometheus.

The first stable release, OpenTofu 1.6.0, shipped on 2024-01-10. Features that Terraform 1.5 had already added, such as the `import` and `check` blocks, were part of OpenTofu from that first release. There was never an OpenTofu 1.5.

### Timeline

```mermaid
timeline
    title OpenTofu milestones
    2023 : 2023-08-10 Terraform moves to BSL 1.1
         : 2023-08-15 OpenTF manifesto
         : 2023-09-20 Linux Foundation announces OpenTofu
    2024 : 2024-01-10 v1.6 GA
         : 2024-04-30 v1.7
         : 2024-07-29 v1.8
    2025 : 2025-01-09 v1.9
         : CNCF Sandbox
         : 2025-06-24 v1.10
         : 2025-12-09 v1.11
    2026 : 2026-05-14 v1.12
         : 2026-09-30 v1.13
```

| Date | Release / event | Headline features |
|---|---|---|
| 2023-08-10 | Terraform moves to BSL 1.1 | — |
| 2023-08-15 | OpenTF manifesto published | — |
| 2023-09-20 | Linux Foundation announces OpenTofu | Neutral governance |
| 2024-01-10 | **1.6.0** (first stable release) | `tofu test` GA; `import` and `check` blocks inherited from Terraform 1.5 |
| 2024-04-30 | **1.7.0** | State and plan encryption, `removed` block, provider-defined functions, `import` with `for_each` |
| 2024-07-29 | **1.8.0** | Early evaluation (variables in `backend` and module `source`), `.tofu` files, test mocks and overrides |
| 2025-01-09 | **1.9.0** | Provider `for_each`, `-exclude` flag |
| 2025 | CNCF Sandbox | OpenTofu joins the CNCF |
| 2025-06-24 | **1.10.0** | OCI registries for modules and providers, S3 native locking (`use_lockfile`), `deprecated` on variables/outputs |
| 2025-12-09 | **1.11.0** | Ephemeral values and resources, write-only attributes, `enabled` meta-argument in `lifecycle` |
| 2026-05-14 | **1.12.0** | `lifecycle { destroy = false }`, `const` variables |
| 2026-09-30 | **1.13.0** | `convert()` function, wildcard overrides in tests |

This course targets **OpenTofu 1.13**. Module 17 ([What's New and Upgrades](../17-whats-new-and-upgrades/17-whats-new-and-upgrades.md)) goes through each release in detail.

### Feature Parity and Divergence

OpenTofu started as a fork at parity with Terraform 1.5. Since then, both projects have added features independently, sometimes the same feature in different releases.

| Feature | OpenTofu | Terraform |
|---|---|---|
| `import` and `check` blocks | ✅ since 1.6 (inherited) | ✅ 1.5+ |
| State and plan encryption | ✅ 1.7+ | ❌ Not available |
| `removed` block | ✅ 1.7+ | ✅ 1.7+ |
| Provider-defined functions | ✅ 1.7+ | ✅ 1.8+ |
| Early evaluation of variables in `backend` / module `source` | ✅ 1.8+ | ❌ Not available at the time of writing |
| `.tofu` file extension | ✅ 1.8+ | ❌ (OpenTofu-only by design) |
| Provider `for_each` | ✅ 1.9+ | ❌ Not available at the time of writing |
| `-exclude` flag | ✅ 1.9+ | ❌ Not available at the time of writing |
| OCI registry module/provider sources | ✅ 1.10+ | ❌ Not available at the time of writing |
| Ephemeral values and resources | ✅ 1.11+ | ✅ 1.10+ |
| Write-only attributes | ✅ 1.11+ | ✅ 1.11+ |
| Provider/module registry | `registry.opentofu.org` | `registry.terraform.io` |
| Licence | MPL-2.0 | BSL 1.1 |
| Governance | Linux Foundation, CNCF Sandbox | HashiCorp (an IBM company) |

> **About the registry:** OpenTofu has its **own** public registry at `registry.opentofu.org`. When you write `source = "hashicorp/local"`, OpenTofu expands it to `registry.opentofu.org/hashicorp/local` (you can see this in the `tofu graph` output later in this module). Most providers and modules published for Terraform are also available there, so existing configurations usually work unchanged.

### When to Choose OpenTofu

- You want a permissively licensed, community-governed tool
- Your company has restrictions on BSL-licensed software
- You want state and plan encryption at rest natively
- You are building tooling or services around IaC
- You are migrating from Terraform — the migration path is straightforward (see Module 16, [Migrating from Terraform](../16-migrating-from-terraform/16-migrating-from-terraform.md))

[↑ Back to TOC](#table-of-contents)

---

## How OpenTofu Works Internally

Understanding the internals makes you a significantly better practitioner. Here is what happens when you run `tofu plan` or `tofu apply`.

### The Provider Protocol (gRPC)

OpenTofu's architecture is a **plugin system**. The core engine does not know anything about AWS, GCP, or any specific platform. Instead, it communicates with **provider plugins** via **gRPC** — a high-performance remote procedure call protocol.

```mermaid
flowchart TB
    core["OpenTofu Core<br/>(HCL parser, DAG, state management, plan engine)"]
    local["local provider<br/>(separate process)"]
    random["random provider<br/>(separate process)"]
    core -- "gRPC (protocol v5/v6)<br/>Unix socket / loopback TCP" --> local
    core -- "gRPC (protocol v5/v6)<br/>Unix socket / loopback TCP" --> random
```

Each provider is a separate OS process. The provider binary:
1. Implements the gRPC provider protocol (version 5 or 6)
2. Exposes resource schemas (what arguments/attributes exist)
3. Implements the operations for each resource type: planning a change, applying it, reading current values, importing

> **Under the hood:** When you run `tofu init`, OpenTofu downloads provider binaries from the registry and stores them in `.terraform/providers/`. When you run `plan` or `apply`, OpenTofu launches each required provider as a child process. The provider starts a gRPC server on a **Unix domain socket** (on Windows, a **loopback TCP** port on `127.0.0.1`) and prints a single **handshake line** on its stdout telling OpenTofu the protocol version and where to connect. Only that handshake goes over stdout; every RPC after it goes over the socket.

### The Dependency Graph (DAG)

Before executing any operations, OpenTofu builds a **Directed Acyclic Graph (DAG)** of all resources in your configuration.

- **Directed**: edges represent dependencies (A depends on B → edge from A to B)
- **Acyclic**: no circular dependencies allowed (would cause infinite loops)

OpenTofu builds this graph from:
1. **Implicit dependencies**: when one resource references an attribute of another (`local_file.a.filename` in resource B creates an edge B → A)
2. **Explicit dependencies**: when you use `depends_on = [local_file.a]`

Example graph for the configuration in [`examples/`](examples/README.md) (arrows show the order of creation):

```mermaid
flowchart LR
    pet["random_pet.name"] --> config["local_file.config"] --> notify["terraform_data.notify"]
    suffix["random_string.suffix"]
```

`random_string.suffix` depends on nothing and nothing depends on it, so OpenTofu creates it at the same time as `random_pet.name`. OpenTofu executes independent branches of the graph **in parallel** (default parallelism: 10, change it with `-parallelism=N`).

You can print the graph yourself with `tofu graph`. It writes the graph in Graphviz DOT format. These are the resource-to-resource edges from the real output for the example (each arrow reads "depends on", so it points the opposite way from the diagram above):

```text
"[root] local_file.config (expand)" -> "[root] random_pet.name (expand)"
"[root] terraform_data.notify (expand)" -> "[root] local_file.config (expand)"
```

> **Under the hood:** OpenTofu walks the graph in topological order. Nodes with no dependencies run first; a node starts as soon as everything it depends on is finished. The full `tofu graph` output also contains provider, variable and output nodes. To render it as an image, pipe it into Graphviz: `tofu graph | dot -Tsvg > graph.svg`. Module 12 ([Advanced Patterns](../12-advanced-patterns/12-advanced-patterns.md)) goes deeper into graph internals and parallelism.

### Plan Phases

When you run `tofu plan`, three things happen in sequence:

1. **Refresh** — OpenTofu asks each provider for the current real-world values of every managed resource and updates an **in-memory copy** of the state. The state file on disk is **not** changed by `tofu plan`. (Skip the refresh with `-refresh=false`.)

2. **Diff** — OpenTofu compares the refreshed state against your configuration (the desired state). For each resource, it determines: no change / update-in-place / destroy and recreate / create new. Values that cannot be known until the resource exists are shown as `(known after apply)`.

3. **Output** — The diff is printed as human-readable plan output and, optionally, saved as a plan file with `-out=tfplan`.

### Apply Phases

When you run `tofu apply` (or `tofu apply tfplan`):

1. If no plan file was given, OpenTofu first runs a fresh plan and asks for confirmation
2. OpenTofu walks the DAG in dependency order, running independent nodes in parallel
3. For each resource, it asks the provider to make the change (create, update in place, or delete)
4. After each resource change, its new attributes are written to the state
5. If a resource fails, OpenTofu starts no new operations, lets in-flight ones finish, and reports the error; changes that already succeeded remain in state

[↑ Back to TOC](#table-of-contents)

---

## The Core Workflow

Every OpenTofu project uses the same commands:

```bash
# 1. Initialise the working directory (providers, modules, backend)
tofu init

# 2. Preview changes (no real-world changes made)
tofu plan

# 3. Apply changes
tofu apply

# 4. Remove all managed resources
tofu destroy
```

### `tofu init`

- Downloads provider plugins declared in `required_providers`
- Sets up the backend (local by default)
- Installs child module sources
- Creates the `.terraform/` directory and the `.terraform.lock.hcl` dependency lock file

Must be re-run when you:
- Add a new provider
- Change backend configuration
- Add a new module source

### `tofu plan`

- Reads current state (from the state file, refreshed in memory from the providers)
- Compares with desired state (your configuration)
- Outputs a diff: `+` create, `~` update, `-` destroy, `-/+` destroy and recreate

### `tofu apply`

- Runs a fresh plan (unless given a saved plan file)
- Asks for confirmation: `Do you want to perform these actions?` — only `yes` is accepted
- Executes the changes
- Updates the state file

### `tofu destroy`

- Plans the destruction of all managed resources
- Asks for confirmation
- Deletes all resources and clears them from state

### The Everyday Loop

In real projects — and always in CI/CD — you do not run a bare `tofu apply`. You format, validate, save a plan, review it, and then apply **exactly that plan**:

```mermaid
flowchart LR
    edit["Edit .tf files"] --> fmt["tofu fmt"] --> validate["tofu validate"] --> plan["tofu plan -out=tfplan"] --> review["Review the plan"] --> apply["tofu apply tfplan"]
    review -- "not what you expected" --> edit
    apply --> edit
```

```bash
tofu fmt                 # rewrite files in the canonical style (use -check in CI)
tofu validate            # syntax and type checks, no provider calls to real infrastructure
tofu plan -out=tfplan    # compute the diff and save it to a file
tofu show tfplan         # (optional) show the saved plan again
tofu apply tfplan        # apply exactly the saved plan, no confirmation prompt
```

When you save a plan, OpenTofu tells you how to apply it (real output from the example in this module):

```text
Saved the plan to: tfplan

To perform exactly these actions, run the following command to apply:
    tofu apply "tfplan"
```

Applying a saved plan has two rules you need to know.

**Saved plans go stale.** A plan file records the state it was computed against. If anything changes the state after you saved the plan — a teammate's apply, a CI job, or your own second apply — OpenTofu refuses to apply the old plan. This is real output:

```text
Error: Saved plan is stale

The given plan file can no longer be applied because the state was changed by
another operation after the plan was created.
```

The fix is simple: run `tofu plan -out=tfplan` again, review the new plan, and apply that one.

**Plan files contain secrets.** A plan file holds the full configuration and every planned value, **including values marked `sensitive`, in plaintext**. Treat it like a credentials file:

- Never commit plan files to Git (add `*.tfplan` / `tfplan` to `.gitignore`)
- In CI, store them only as short-lived, access-controlled artifacts
- Delete them after applying
- From OpenTofu 1.7 you can **encrypt plan files** (and state) with the `encryption` block, which this course covers later

[↑ Back to TOC](#table-of-contents)

---

## HCL Primer

HashiCorp Configuration Language (HCL) is the language you write OpenTofu configurations in. It is designed to be human-readable while remaining machine-parseable.

### File Structure

OpenTofu loads **all** `.tf`, `.tf.json` and (from 1.8) `.tofu` files in the current directory — not in subdirectories — and treats them as one configuration. File names are arbitrary; by convention:

| File | Purpose |
|---|---|
| `main.tf` | Primary resources |
| `variables.tf` | Input variable declarations |
| `outputs.tf` | Output value declarations |
| `versions.tf` | `terraform {}` block with version constraints |
| `locals.tf` | Local value declarations |

### Block Types

```hcl
# Resource block: type = "resource", labels = ["local_file", "example"]
resource "local_file" "example" {
  filename = "${path.module}/hello.txt"
  content  = "Hello, OpenTofu!"
}

# Variable block
variable "greeting" {
  type        = string
  description = "The greeting message"
  default     = "Hello"
}

# Output block
output "file_path" {
  value = local_file.example.filename
}

# Local values block
locals {
  message = "${var.greeting}, OpenTofu!"
}

# Pin the OpenTofu version (OpenTofu 1.12+; `required_version` in a .tf file is ignored — see Module 02)
language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

# Settings block (still called "terraform" in OpenTofu, for compatibility)
terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}
```

### Types

HCL supports the following value types:

| Type | Example |
|---|---|
| `string` | `"hello"` |
| `number` | `42`, `3.14` |
| `bool` | `true`, `false` |
| `list(type)` | `["a", "b", "c"]` |
| `map(type)` | `{ key = "value" }` |
| `set(type)` | Like list but unordered and unique |
| `object({...})` | `{ name = "Alice", age = 30 }` |
| `tuple([...])` | `["Alice", 30, true]` |
| `any` | Any type (avoid in validated code) |

### String Interpolation

```hcl
variable "name" {
  default = "world"
}

output "greeting" {
  value = "Hello, ${var.name}!"
}
```

### Comments

```hcl
# This is a single-line comment
// This is also a single-line comment

/* This is a
   multi-line comment */
```

### `.tf` vs `.tofu` Extensions

From **OpenTofu 1.8**, files can use the `.tofu` extension as well as `.tf`. Most of the ecosystem uses `.tf`; Terraform ignores `.tofu` files completely.

The rule is per file name: **if `main.tofu` and `main.tf` both exist in the same directory, OpenTofu loads `main.tofu` and ignores `main.tf`**. Files with different base names are all loaded as usual. This lets a module ship OpenTofu-specific code (for example, using provider `for_each`) next to a Terraform-compatible fallback.

Real output from a directory containing `main.tf` (`output "from" { value = "main.tf" }`), `main.tofu` (`output "from" { value = "main.tofu" }`) and `other.tf` (`output "other" { value = "other.tf" }`):

```text
Outputs:

from = "main.tofu"
other = "other.tf"
```

`main.tf` was skipped, so there is no duplicate `from` output. If the `.tofu` file had a different base name (say `a.tf` and `b.tofu`), both would load and OpenTofu would report `Error: Duplicate output definition`.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

### Exercise 1 — Easy: IaC Anti-Pattern Review

Examine the following shell script that provisions infrastructure. Identify at least **5 IaC anti-patterns** it exhibits and explain why each is problematic.

```bash
#!/bin/bash
# deploy.sh - "Deploy the app"

# Create directories
ssh admin@10.0.1.5 "mkdir -p /opt/myapp/config"

# Copy config
scp config.json admin@10.0.1.5:/opt/myapp/config/

# Install dependencies
ssh admin@10.0.1.5 "apt-get install -y nodejs npm"

# Set port based on today's day of week
if [ $(date +%u) -lt 6 ]; then
  PORT=3000
else
  PORT=8080
fi

ssh admin@10.0.1.5 "echo PORT=$PORT >> /opt/myapp/config/env"

# Start app (don't fail if already running)
ssh admin@10.0.1.5 "nohup node /opt/myapp/server.js &" || true

echo "Done! Probably."
```

Answer key: [`solutions/ex1/README.md`](solutions/ex1/README.md).

---

### Exercise 2 — Medium: Draw the Dependency Graph

Given the following (pseudocode) configuration, draw the dependency graph by hand, then answer the questions below:

```text
Resource A: random_pet.app_name
Resource B: local_file.config
  - references random_pet.app_name.id
Resource C: local_file.readme
  - references local_file.config.filename
Resource D: terraform_data.validate
  - depends_on = [local_file.config, local_file.readme]
Resource E: random_string.token
  (no dependencies)
```

Questions:
1. Which resources can be created in parallel on the first apply?
2. Which resource is created last?
3. If Resource B fails, which resources are blocked?
4. What is the minimum number of sequential "waves" needed to apply all 5 resources?

Check your answers: [`solutions/ex2/`](solutions/ex2/README.md) contains this configuration as real, runnable code. Run `tofu graph` there and compare its edges with your drawing, then run `tofu apply` and watch the creation order.

---

### Exercise 3 — Hard: Tool Comparison Research

Research OpenTofu and one other IaC tool of your choice (Pulumi, AWS CDK, Crossplane, or Ansible). Write a one-page comparison covering:

1. **Execution model**: How does each tool determine what changes to make?
2. **State management**: Does the tool track state? Where is it stored?
3. **Language**: What languages are supported? What are the tradeoffs?
4. **Provider ecosystem**: How large is each tool's provider ecosystem?
5. **Use case fit**: When would you choose one over the other?
6. **Licence and governance**: What are the licensing implications for your organisation?

Your comparison should be specific and cite sources. This is an open research task, so there is no solution file.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. Is OpenTofu declarative or imperative, and what does that mean in practice?

   <details><summary>Answer</summary>

   Declarative. You describe the desired end state (which resources exist, with which settings) and OpenTofu works out the create/update/delete steps needed to get there from the current state.

   </details>

2. Which OpenTofu release added state and plan encryption, and which added provider `for_each`?

   <details><summary>Answer</summary>

   Encryption arrived in 1.7 (2024-04-30). Provider `for_each` arrived in 1.9 (2025-01-09).

   </details>

3. Your colleague says "the `import` block needs OpenTofu 1.5+". What is wrong with that?

   <details><summary>Answer</summary>

   There was never an OpenTofu 1.5. The first stable release was 1.6.0 (2024-01-10). The `import` and `check` blocks came from Terraform 1.5 and have been in OpenTofu since 1.6.

   </details>

4. How does OpenTofu core talk to a provider plugin, and what goes over the provider's stdout?

   <details><summary>Answer</summary>

   It starts the provider as a child process and talks gRPC to it over a Unix domain socket (loopback TCP on Windows). Only the one-line handshake, which says where to connect and which protocol version to use, goes over stdout.

   </details>

5. Does `tofu plan` change the state file when it refreshes?

   <details><summary>Answer</summary>

   No. The refresh updates an in-memory copy of the state, which is used to compute the diff. The state file is written only by commands such as `apply`, `destroy`, `import` or `apply -refresh-only`.

   </details>

6. You ran `tofu plan -out=tfplan`, then a teammate applied a change to the same state. What happens when you run `tofu apply tfplan`, and what should you do?

   <details><summary>Answer</summary>

   OpenTofu refuses with `Error: Saved plan is stale`, because the state changed after the plan was created. Run `tofu plan -out=tfplan` again, review it, and apply the new plan.

   </details>

7. Why should a plan file never be committed to Git?

   <details><summary>Answer</summary>

   It contains the planned values in plaintext, including those marked `sensitive`. Keep plan files out of Git, protect them in CI, delete them after use, or encrypt them (OpenTofu 1.7+).

   </details>

8. A directory contains `main.tf`, `main.tofu` and `network.tf`. Which files does OpenTofu 1.13 load?

   <details><summary>Answer</summary>

   `main.tofu` and `network.tf`. When a `.tofu` file and a `.tf` file share a base name, OpenTofu uses the `.tofu` file and ignores the `.tf` one.

   </details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu Official Documentation](https://opentofu.org/docs/) — Start here for the authoritative reference
- [OpenTofu GitHub Repository](https://github.com/opentofu/opentofu) — Source code, issues, RFCs, and release notes
- [The OpenTofu Manifesto](https://opentofu.org/manifesto/) — Background on why the fork happened
- [Linux Foundation — OpenTofu Project](https://www.linuxfoundation.org/press/announcing-opentofu) — Governance structure
- [OpenTofu Registry](https://search.opentofu.org/) — Search providers and modules on `registry.opentofu.org`
- [HashiCorp BSL Licence FAQ](https://www.hashicorp.com/license-faq) — HashiCorp's perspective (for context)
- [Module 16 — Migrating from Terraform](../16-migrating-from-terraform/16-migrating-from-terraform.md) — Moving an existing Terraform project to OpenTofu
- [Module 17 — What's New and Upgrades](../17-whats-new-and-upgrades/17-whats-new-and-upgrades.md) — Release-by-release feature guide

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| IaC | Manage infrastructure through version-controlled configuration files |
| Declarative | Describe desired state; OpenTofu figures out the steps |
| Idempotency | Running apply twice makes no changes the second time |
| OpenTofu vs Terraform | Same HCL roots, different licence (MPL-2.0 vs BSL) and governance (Linux Foundation / CNCF); OpenTofu adds encryption, provider `for_each`, `.tofu` files and more |
| Releases | 1.6 GA (2024-01-10) through 1.13 (2026-09-30); there was no OpenTofu 1.5 |
| Providers | Separate processes speaking gRPC over a local socket |
| DAG | OpenTofu builds a dependency graph and walks it in parallel; inspect it with `tofu graph` |
| Plan/Apply | Plan = preview (state file untouched); Apply = execute changes and write state |
| Saved plans | `plan -out` then `apply <planfile>`; stale plans are rejected; plan files hold secrets |
| HCL | Human-readable config language; `.tf`/`.tofu` files loaded from the working directory |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 02 — Installation & Setup](../02-installation/02-installation.md)**

Install OpenTofu, set up your editor, learn about version managers and environment variables — and run your first configuration.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
