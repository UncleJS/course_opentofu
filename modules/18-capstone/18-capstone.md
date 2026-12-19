<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 18 — Capstone: A Platform Config Fleet

[![Module](https://img.shields.io/badge/module-18%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Advanced-red?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-480%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [The Brief](#the-brief)
  - [What you build](#what-you-build)
  - [Requirements](#requirements)
  - [Ground rules](#ground-rules)
- [Architecture](#architecture)
  - [Workspaces or separate state?](#workspaces-or-separate-state)
  - [Repository layout](#repository-layout)
- [Getting Started](#getting-started)
- [Milestones](#milestones)
  - [Milestone 1 — One state per environment](#milestone-1--one-state-per-environment)
  - [Milestone 2 — A reusable service module](#milestone-2--a-reusable-service-module)
  - [Milestone 3 — Fleet, inventory and deployments](#milestone-3--fleet-inventory-and-deployments)
  - [Milestone 4 — Guard rails](#milestone-4--guard-rails)
  - [Milestone 5 — Encrypt state and plans](#milestone-5--encrypt-state-and-plans)
  - [Milestone 6 — Refactor without destroying anything](#milestone-6--refactor-without-destroying-anything)
  - [Milestone 7 — A test suite](#milestone-7--a-test-suite)
  - [Milestone 8 — Policy and CI](#milestone-8--policy-and-ci)
- [Grading Rubric](#grading-rubric)
- [Stretch Goals](#stretch-goals)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Course Complete — Where Next](#course-complete--where-next)

---

## Overview

This is the final project. You take a small, deliberately naive configuration and grow it, milestone by milestone, into something a platform team could run: a reusable module, three environments with their own encrypted state, guard rails, a safe refactor, a test suite, policy as code and a CI pipeline. Nothing here is new. Every milestone points back to the module that taught the idea. What is new is putting it all together in one codebase where the parts have to agree with each other.

Everything runs offline with the `hashicorp/local` and `hashicorp/random` providers and the built-in `terraform_data`. "Infrastructure" here means config files on disk. The decisions are the same ones you would make for cloud resources, but a mistake costs nothing.

### Learning objectives

By the end of this module you will be able to:

- Design a multi-environment OpenTofu project and justify how its state is split.
- Build a child module with typed, validated inputs, useful outputs and guard rails.
- Encrypt existing state in place and migrate three environments without data loss.
- Rename and retire resources with `moved` and `removed` blocks, with a plan that shows no destroys.
- Protect the result with `tofu test`, Rego policies on the plan JSON, and a CI pipeline.

### Prerequisites

- Modules 01–12 and 15. Modules 13, 14, 16 and 17 help but are not required.
- OpenTofu **1.13** or later, [`conftest`](https://www.conftest.dev/) and `shellcheck`. The course checker image (see [Getting Started](#getting-started)) has all three.

[↑ Back to TOC](#table-of-contents)

---

## The Brief

You join a platform team. Each application team runs a few services, and each service needs a config file in every environment. Today someone copies files by hand and the environments have drifted apart. Your job is to make OpenTofu the single source of truth.

### What you build

For each environment (`dev`, `staging`, `prod`), OpenTofu renders:

| Output | Path | Contents |
|---|---|---|
| One config per service | `output/<env>/<service>/service.conf` | Name, stable id, image, port, replicas, log level, env vars, labels |
| A fleet inventory | `output/<env>/inventory.yaml` | Every service's id, endpoint, image tag and replica count |
| A debug dump (optional) | `output/<env>/debug.json` | The fully resolved input, only when `debug = true` |

Each service also gets a **stable id** (`api-1cc8de4f`) that other systems store, and a **deployment marker** (`terraform_data`) that is replaced on every new release or config change, as a stand-in for a deploy job.

### Requirements

| # | Requirement | Taught in |
|---|---|---|
| R1 | One state file per environment, selected explicitly on every command; justify the choice against workspaces | [07](../07-workspaces/07-workspaces.md#alternatives-to-workspaces), [09](../09-backends-and-remote-state/09-backends-and-remote-state.md#backend-settings-from-variables-early-evaluation) |
| R2 | A reusable child module with typed inputs using `optional()` attributes, validation and outputs | [04](../04-variables-and-outputs/04-variables-and-outputs.md#optional-in-object-types), [06](../06-modules/06-modules.md#module-development-best-practices) |
| R3 | `for_each` over a map of services; files rendered with `templatefile()` | [06](../06-modules/06-modules.md#for_each-and-count-on-modules), [08](../08-functions-and-expressions/08-functions-and-expressions.md#templatefile-deep-dive) |
| R4 | `terraform_data` with `triggers_replace` and `replace_triggered_by` | [03](../03-providers-and-resources/03-providers-and-resources.md#the-terraform_data-resource), [12](../12-advanced-patterns/12-advanced-patterns.md#replace_triggered_by) |
| R5 | Preconditions, a postcondition and `check` blocks; a prod-only `prevent_destroy` | [12](../12-advanced-patterns/12-advanced-patterns.md#custom-conditions-and-check-blocks), [07](../07-workspaces/07-workspaces.md#protecting-an-environment-dynamic-prevent_destroy) |
| R6 | State and plan encryption (`pbkdf2` + `aes_gcm`), passphrase never in code; existing state migrated | [09](../09-backends-and-remote-state/09-backends-and-remote-state.md#state-encryption-basics-opentofu-17), [15](../15-security-and-policy/15-security-and-policy.md#enforced-and-fallback) |
| R7 | A refactor with `moved` and `removed` that destroys nothing | [05](../05-state-management/05-state-management.md#refactoring-without-destroying-moved-removed-and-import), [12](../12-advanced-patterns/12-advanced-patterns.md#refactoring-with-moved-and-removed) |
| R8 | A `tofu test` suite: mocked unit tests, `expect_failures`, one real integration run | [11](../11-testing/11-testing.md#mocks-and-overrides) |
| R9 | Rego policies with their own tests, a policy script, and a CI workflow | [15](../15-security-and-policy/15-security-and-policy.md#policy-as-code), [10](../10-cicd-integration/10-cicd-integration.md#github-actions-workflow) |
| R10 | At least one OpenTofu-only feature | [17](../17-whats-new-and-upgrades/17-whats-new-and-upgrades.md) |

The reference solution uses six OpenTofu-only features: early evaluation in the backend block, `const` variables, `lifecycle { enabled }`, dynamic `prevent_destroy`, `removed` with `destroy = false`, and state/plan encryption.

### Ground rules

- **No secrets in Git.** The only passphrases in the repository are fake values marked as such: the one in `solution/.course-check.tfvars`, which the course checker uses, and the fork-PR placeholder in `ci.yml` (used only by jobs that never read real state). They protect nothing.
- **Plan before apply, every time.** Each acceptance criterion names the plan you must see before you apply.
- **No hand edits** to `state/` or `output/`. If you have to touch state, use `tofu state` commands or a block in the code.
- **Versions.** Like every example in this course, `versions.tf` declares `required_providers` and a top-level `language { compatible_with { opentofu = ">= 1.13.0" } }`, and no `required_version`.

[↑ Back to TOC](#table-of-contents)

---

## Architecture

```mermaid
flowchart LR
    subgraph inputs["Inputs"]
        TFV["env/&lt;env&gt;.tfvars<br/>services, labels, release"]
        PASS["TF_VAR_state_passphrase<br/>or TF_ENCRYPTION"]
    end

    subgraph root["Root module"]
        SVC["module.service[for_each]"]
        INV["local_file.fleet_inventory"]
        DBG["local_file.debug_dump<br/>enabled = var.debug"]
        CHK{{"check fleet_capacity"}}
    end

    subgraph child["modules/service"]
        RID["random_id.service<br/>prevent_destroy in prod"]
        CONF["local_file.config<br/>pre/postconditions"]
        DEP["terraform_data.deployment<br/>replace_triggered_by"]
    end

    STATE[("state/&lt;env&gt;.tfstate<br/>aes_gcm encrypted")]
    OUT["output/&lt;env&gt;/..."]

    TFV --> root
    PASS --> STATE
    SVC --> child
    RID --> CONF --> DEP
    SVC --> INV
    root --> STATE
    CONF --> OUT
    INV --> OUT
    DBG --> OUT
```

The delivery side wraps the same code:

```mermaid
flowchart LR
    PR["Pull request"] --> S["static<br/>fmt, validate,<br/>conftest verify, shellcheck"]
    PR --> T["test<br/>tofu test"]
    S --> P
    T --> P["plan (matrix)<br/>dev, staging, prod"]
    P --> C{"conftest on<br/>plan JSON"}
    C -->|pass| R["Review and apply"]
    C -->|fail| X["Blocked"]
```

### Workspaces or separate state?

All three environments run the **same code**, so this is the textbook case for CLI workspaces. The solution still uses **one state file per environment, chosen by a variable** in the backend block, for three reasons from [Module 07](../07-workspaces/07-workspaces.md#workspace-limitations-and-anti-patterns):

1. **No hidden selection.** With workspaces, the environment is whatever `tofu workspace select` chose last, and the wrong-workspace accident is the classic outage ([Limitation 2](../07-workspaces/07-workspaces.md#limitation-2-wrong-workspace-accidents)). Here the environment is in every command (`-var-file=env/prod.tfvars`), and a mismatch between the initialised backend and the var file stops the run.
2. **Room to grow apart.** When prod moves to a remote backend with its own credentials, only the backend block changes; with workspaces every environment shares one backend and one set of permissions.
3. **One source of truth for the name.** `var.environment` drives the state path, the output directory, the labels and the guard rails. There is no second name (`terraform.workspace`) to keep in sync.

The cost: you must re-run `tofu init -reconfigure` when you switch environments. That is the point.

### Repository layout

```text
modules/18-capstone/
├── 18-capstone.md              this lesson
├── starter/                    where you start: plans and applies, full of TODOs
└── solution/                   the reference solution
    ├── versions.tf             language + required_providers
    ├── state.tf                backend "local", path from var.environment
    ├── encryption.tf           pbkdf2 + aes_gcm, enforced
    ├── variables.tf  main.tf  outputs.tf  refactor.tf
    ├── env/                    dev.tfvars  staging.tfvars  prod.tfvars
    ├── templates/              inventory.yaml.tftpl
    ├── modules/service/        the child module
    ├── tests/                  unit.tftest.hcl  integration.tftest.hcl
    ├── policy/                 *.rego and *_test.rego
    ├── scripts/policy-check.sh
    └── .github/workflows/ci.yml
```

[↑ Back to TOC](#table-of-contents)

---

## Getting Started

Work on a copy of `starter/` so you can compare with `solution/` at any time:

```bash
cp -r modules/18-capstone/starter ~/capstone
cd ~/capstone
tofu init
tofu apply -var-file=env/dev.tfvars
```

The starter applies as it is: three service configs, a plain-text inventory and a legacy `hosts` file (5 resources). Apply **dev only** for now. Until Milestone 1 splits the state, all three environments share one `terraform.tfstate`, and every file path contains the environment (`output/dev/…`), so applying `env/staging.tfvars` afterwards would destroy the dev files and create staging ones in their place (`Plan: 5 to add, 0 to change, 5 to destroy.`). Run `tofu plan -var-file=env/staging.tfvars` if you want to see that. You start each environment from scratch in Milestone 1.

No local `tofu` or `conftest`? The course checker image has OpenTofu, `conftest`, `shellcheck` and `actionlint`. Build it with rootless Podman and work inside it:

```bash
podman build -t localhost/course-opentofu -f Containerfile .
podman run --rm -it --entrypoint bash localhost/course-opentofu
# inside the container:
cd /course/modules/18-capstone/starter
```

The container is removed on exit (`--rm`), so copy your work out with `podman cp` before you leave, or keep your project in Git and push from inside.

Each milestone below has **acceptance criteria**: commands and the output you must see. The outputs shown are real, captured from the reference solution with OpenTofu 1.13.12. Ids and UUIDs will differ on your machine.

[↑ Back to TOC](#table-of-contents)

---

## Milestones

Each milestone is worth points in the [rubric](#grading-rubric). Do them in order: later milestones assume the earlier ones.

### Milestone 1 — One state per environment

**Goal.** Each environment has its own state file, and the environment is explicit on every command.

**Requirements.**

- `state.tf` with `backend "local" { path = "state/${var.environment}.tfstate" }`.
- `var.environment`: `const = true` (OpenTofu 1.12+) and a validation that allows only `dev`, `staging` and `prod`.
- A short comment (or a note in your README) that justifies separate state over workspaces.

**Acceptance criteria.**

```bash
rm -f terraform.tfstate*          # the shared starter state, from before Milestone 1
for e in dev staging prod; do
  tofu init -reconfigure -var-file=env/$e.tfvars
  tofu apply -var-file=env/$e.tfvars
done
ls state/
```

```
dev.tfstate
prod.tfstate
staging.tfstate
```

Initialise prod, then plan with the dev values. OpenTofu must refuse:

```bash
tofu init -reconfigure -var-file=env/prod.tfvars
tofu plan -var-file=env/dev.tfvars
```

```
Error: Backend initialization required: please run "tofu init"

Reason: Backend configuration block has changed
```

<details><summary>Hints</summary>

- Only variables and locals that do not depend on resources may appear in a backend block. This is early evaluation ([Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#early-evaluation), [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md#backend-settings-from-variables-early-evaluation)).
- `const = true` makes the "usable during init" promise explicit ([Module 04](../04-variables-and-outputs/04-variables-and-outputs.md#const-112)).
- `tofu init` needs the var file too, or it will prompt for `environment`.
- The reference solution gives `environment` a default of `"dev"` (the least dangerous one) so that tools which run `tofu validate` without a var file still work. Decide whether you want that.

</details>

### Milestone 2 — A reusable service module

**Goal.** `modules/service` renders one service's config from a template, with typed and validated inputs.

**Requirements.**

- Root `var.services` is a `map(object({...}))`. Only `port` is required; `replicas` (1), `image_tag` (`"1.0.0"`), `public` (false), `log_level` (`"info"`) and `env_vars` (`{}`) are `optional()` with those defaults.
- The module takes `name`, `environment`, `release`, `spec`, `output_dir` and `labels`. Validate at least: `name` matches `^[a-z][a-z0-9-]{1,30}$`; port 1024–65535; replicas 1–10; `log_level` one of `debug`, `info`, `warn`, `error`.
- `random_id.service` (4 bytes, prefix `"<name>-"`) gives each service a stable id.
- `service.conf` is rendered with `templatefile()` and contains a `port = <port>` line.
- Outputs: `service_id`, `config_path`, `endpoint` (`http://<name>.<env>.internal:<port>`), and a `summary` object for the inventory.
- Root labels: `merge({ environment, managed_by = "opentofu" }, var.labels)`.

**Acceptance criteria.**

```bash
tofu init -reconfigure -var-file=env/prod.tfvars
tofu apply -var-file=env/prod.tfvars
cat output/prod/api/service.conf
```

```
# api (prod) - generated by OpenTofu, do not edit by hand
[service]
name      = api
id        = api-0b2703f9
image     = registry.example.internal/api:1.3.2
port      = 8080
replicas  = 3
public    = false
log_level = warn

[env]

[labels]
cost_center = cc-2002
environment = prod
managed_by = opentofu
owner = platform-team
```

`replicas = 3` and `log_level = warn` come from `env/prod.tfvars`. In the starter they were silently dropped, because the object type did not declare them: OpenTofu 1.13.12 converts the value to the declared type and discards extra attributes without a warning.

<details><summary>Hints</summary>

- [`optional()` in object types](../04-variables-and-outputs/04-variables-and-outputs.md#optional-in-object-types) and [validation rules](../04-variables-and-outputs/04-variables-and-outputs.md#validation-rules).
- Pass the whole object: `spec = each.value`. Declare the same object type (with the same defaults) in the module, so the module also works on its own.
- Sort map keys in templates (`%{ for k in sort(keys(labels)) ~}`) so the file does not change between runs ([Module 08](../08-functions-and-expressions/08-functions-and-expressions.md#whitespace-control-with-)).
- Adding `random_id` creates one id per service and replaces each `service.conf`, because its content now includes the id. Nothing else should change.

</details>

### Milestone 3 — Fleet, inventory and deployments

**Goal.** A YAML inventory of the fleet, an optional debug dump, and deployment markers that follow releases and config changes.

**Requirements.**

- `templates/inventory.yaml.tftpl` renders `environment`, `release` and every service's `summary`. The resource stays `local_file.inventory` until Milestone 6. Only its file name changes to `inventory.yaml`.
- `local_file.debug_dump` writes `debug.json` (mode `0600`) only when `var.debug = true`. Use `lifecycle { enabled = var.debug }`, not `count`.
- In the module, `terraform_data.deployment` stores `{service, release, config hash}`. It is replaced when `release` changes (`triggers_replace`) and whenever `local_file.config` is replaced (`replace_triggered_by`).
- Root outputs: `environment`, `endpoints`, `service_ids`, `deployment_ids`, `inventory_path`.

**Acceptance criteria.** `tofu output -var-file=env/dev.tfvars` after the apply:

```
deployment_ids = {
  "api" = "c621a024-0ff3-99f2-f035-1efb780c25df"
  "web" = "ee3d8a34-115d-b126-42a4-b6f77382fd7f"
  "worker" = "9b4ed236-17cf-f223-5f09-457afcd29578"
}
endpoints = {
  "api" = "http://api.dev.internal:8080"
  "web" = "http://web.dev.internal:8081"
  "worker" = "http://worker.dev.internal:8082"
}
environment = "dev"
inventory_path = "output/dev/inventory.yaml"
service_ids = {
  "api" = "api-1cc8de4f"
  "web" = "web-06dfe1ed"
  "worker" = "worker-528bd245"
}
```

A new release replaces every deployment marker (and the inventory, which shows the release), but keeps every id and config:

```bash
tofu plan -var-file=env/dev.tfvars -var release=2026.12.2
```

```
  # local_file.fleet_inventory must be replaced
  # module.service["api"].terraform_data.deployment must be replaced
  # module.service["web"].terraform_data.deployment must be replaced
  # module.service["worker"].terraform_data.deployment must be replaced
Plan: 4 to add, 0 to change, 4 to destroy.
```

Changing one service's port replaces only that service's config and deployment:

```
  # local_file.fleet_inventory must be replaced
  # module.service["api"].local_file.config must be replaced
  # module.service["api"].terraform_data.deployment will be replaced due to changes in replace_triggered_by
Plan: 3 to add, 0 to change, 3 to destroy.
```

`tofu plan -var-file=env/dev.tfvars -var debug=true`:

```
  # local_file.debug_dump will be created
Plan: 1 to add, 0 to change, 0 to destroy.
```

(Plans from here on show the final resource names `module.service` and `local_file.fleet_inventory`. Before Milestone 6 yours say `module.svc` and `local_file.inventory`.)

<details><summary>Hints</summary>

- [`terraform_data`](../03-providers-and-resources/03-providers-and-resources.md#the-terraform_data-resource) and [`replace_triggered_by`](../12-advanced-patterns/12-advanced-patterns.md#replace_triggered_by). `local_file` has no in-place updates: any content change is a replacement, which is exactly what `replace_triggered_by` reacts to.
- [`enabled` (1.11+)](../03-providers-and-resources/03-providers-and-resources.md#enabled-111): a disabled resource evaluates to `null`, so an output needs `try(local_file.debug_dump.filename, null)`.
- Build the inventory map with `{ for name, svc in module.service : name => svc.summary }`.

</details>

### Milestone 4 — Guard rails

**Goal.** Bad input fails early with a clear message; risky-but-legal input warns; prod identities cannot be destroyed by accident.

**Requirements.**

- Root validation: at least one service; every port unique; `release` matches `YYYY.M.N`.
- Module preconditions on `local_file.config`: prod needs `replicas >= 2`; no `debug` logging in prod.
- A postcondition: the rendered content has exactly one `port = <port>` line.
- `check "non_prod_is_small"` in the module (warn above 3 replicas outside prod) and `check "fleet_capacity"` in the root (warn above 6 replicas in total outside prod).
- `random_id.service` has `lifecycle { prevent_destroy = local.is_prod }`, so it is protected in prod only (OpenTofu 1.12+).
- An output precondition: one module instance per configured service.

**Acceptance criteria.** Each command must fail (or warn) with **your** message:

Two services on one port:

```
Error: Invalid value for variable

  on variables.tf line 43:
  43: variable "services" {
    ├────────────────
    │ var.services is map of object with 2 elements

Every service needs its own port; two or more services share one.
```

Prod with one replica:

```
Error: Resource precondition failed

  on modules/service/main.tf line 39, in resource "local_file" "config":
  39:       condition     = !local.is_prod || var.spec.replicas >= 2
    ├────────────────
    │ local.is_prod is true
    │ var.spec.replicas is 1

Service "api": prod needs at least 2 replicas (got 1).
```

An oversized dev fleet only warns, and the plan continues:

```
Warning: Check block assertion failed

  on main.tf line 59, in check "fleet_capacity":
  59:     condition     = var.environment == "prod" || sum([for s in values(var.services) : s.replicas]) <= 6
    ├────────────────
    │ var.environment is "dev"
    │ var.services is map of object with 3 elements

The dev fleet runs 8 replicas in total; non-prod budget is 6.
```

`tofu destroy -var-file=env/prod.tfvars` is refused:

```
Error: Resource instance cannot be destroyed

  on modules/service/main.tf line 16:
  16: resource "random_id" "service" {

Resource instance module.service["api"].random_id.service has prevent_destroy
set, but the plan calls for it to be destroyed.
```

`tofu destroy -var-file=env/dev.tfvars` still works.

<details><summary>Hints</summary>

- Which tool to use: [Module 12 — custom conditions and `check` blocks](../12-advanced-patterns/12-advanced-patterns.md#custom-conditions-and-check-blocks). Validation checks one input; preconditions check assumptions before a resource is touched; postconditions check what the provider returned; `check` blocks warn.
- Postconditions on `local_file` should test `self.content`, not the file on disk ([the `fileexists(self.filename)` trap](../12-advanced-patterns/12-advanced-patterns.md#the-fileexistsselffilename-trap)).
- [Dynamic `prevent_destroy`](../07-workspaces/07-workspaces.md#protecting-an-environment-dynamic-prevent_destroy) may only use symbols from its own module, so compute `is_prod` in the module.
- **Retiring a service** is deliberately hard, and not only in prod. Remove `worker` from an env file and plan: the module instance no longer exists, so `local.is_prod` cannot be evaluated for it, and OpenTofu stops. On 1.13.12 this happens in **every** environment, dev included, because the value that would tell dev from prod is exactly the one that is missing:

  ```
  Error: Invalid value for prevent_destroy

    on modules/service/main.tf line 21, in resource "random_id" "service":
    21:     prevent_destroy = local.is_prod
      ├────────────────
      │ local.is_prod will be known only after apply
  ```

  The reviewed way out, in any environment, is to release the id on purpose, `tofu state rm 'module.service["worker"].random_id.service'`, after which the plan destroys only the config and deployment marker (`Plan: 1 to add, 0 to change, 3 to destroy.`). The error also suggests `-exclude`, but that only postpones the problem: the id stays in state and the next plan stops again.
- `prevent_destroy` only guards resources that are still in the configuration. If a whole `module` block disappears or is renamed without a `moved` block, there is no `lifecycle` left to evaluate, and the plan destroys the ids even in prod (see Milestone 6).

</details>

### Milestone 5 — Encrypt state and plans

**Goal.** All three existing state files are encrypted in place, saved plans too, and unencrypted state is refused from then on.

**Requirements.**

- `var.state_passphrase`: `sensitive`, at least 16 characters, **no default**. Supply it with `TF_VAR_state_passphrase` (or put the whole `encryption` block in `TF_ENCRYPTION`).
- `encryption.tf`: `key_provider "pbkdf2"`, `method "aes_gcm"`, for both `state` and `plan`.
- Migrate with a temporary `method "unencrypted"` as `fallback`, apply each environment, then remove the fallback and set `enforced = true`.

**Acceptance criteria.** Step 1, the migration config (temporary):

```hcl
method "unencrypted" "migrate" {}

state {
  method = method.aes_gcm.main
  fallback {
    method = method.unencrypted.migrate
  }
}
# same for plan { ... }
```

```bash
export TF_VAR_state_passphrase='choose-your-own-long-passphrase'
for e in dev staging prod; do
  tofu init -reconfigure -var-file=env/$e.tfvars
  tofu apply -var-file=env/$e.tfvars
done
```

```
Warning: Unencrypted method configured
Method unencrypted is present in configuration. This is a security risk and
...
Apply complete! Resources: 0 added, 0 changed, 0 destroyed.
```

The state file is no longer readable JSON state:

```bash
head -c 120 state/prod.tfstate
```

```
{"serial":2,"lineage":"31464bc6-ef86-d0f4-fd62-0d942d4641eb","meta":{"key_provider.pbkdf2.main":"eyJzYWx0IjoiaE1pR3pPZ29E
```

Step 2: remove the `unencrypted` method and the fallbacks, add `enforced = true`, and plan each environment: `No changes. Your infrastructure matches the configuration.`

Step 3: a wrong passphrase is refused:

```
Error: Error acquiring the state lock

Error message: failed to write backup file: decryption failed for all
provided methods
attempted decryption failed for state: decryption failed: cipher: message
authentication failed
```

<details><summary>Hints</summary>

- [Module 09 — encrypting existing state](../09-backends-and-remote-state/09-backends-and-remote-state.md#encrypting-existing-state) and [Module 15 — `enforced` and `fallback`](../15-security-and-policy/15-security-and-policy.md#enforced-and-fallback).
- Apply **every** environment while the fallback is in place. An environment you skip keeps plain state, and with `enforced = true` it can no longer be read.
- The passphrase comes from a variable, so every command that reads state or a saved plan needs it, including `tofu show`, `tofu output` and `tofu state list`.
- Losing the passphrase means losing the state. Store it in your password manager or secret store before you migrate.
- [`TF_ENCRYPTION`](../15-security-and-policy/15-security-and-policy.md#tf_encryption-keeping-keys-out-of-the-code) can replace the whole block if you would rather keep key configuration out of the code.

</details>

### Milestone 6 — Refactor without destroying anything

**Goal.** Clean up the names left over from the starter. The plan must show **zero** creates and destroys in every environment.

**Requirements.**

- Rename the module call `module.svc` to `module.service`.
- Rename `local_file.inventory` to `local_file.fleet_inventory`.
- Delete `local_file.legacy_hosts` from the code, but leave `output/<env>/hosts` on disk, because old tooling still reads it.
- Put the `moved` and `removed` blocks in `refactor.tf` with a comment on when they can be deleted.

**Acceptance criteria.** For each environment:

```bash
tofu init -reconfigure -var-file=env/prod.tfvars
tofu plan -var-file=env/prod.tfvars
```

```
  # local_file.inventory has moved to local_file.fleet_inventory
  # module.svc["api"].local_file.config has moved to module.service["api"].local_file.config
  # module.svc["api"].random_id.service has moved to module.service["api"].random_id.service
  # module.svc["api"].terraform_data.deployment has moved to module.service["api"].terraform_data.deployment
  ...
  # module.svc["worker"].terraform_data.deployment has moved to module.service["worker"].terraform_data.deployment

  # local_file.legacy_hosts will be removed from the OpenTofu state but will not be destroyed

Plan: 0 to add, 0 to change, 0 to destroy, 1 to forget.

Warning: Resource will be removed from the state

After this plan is applied, the resource local_file.legacy_hosts will not be
managed anymore by OpenTofu.
```

```
Apply complete! Resources: 0 added, 0 changed, 0 destroyed, 1 forgotten.
```

`ls output/prod/hosts` still shows the file, and `tofu output service_ids` shows the **same ids** as before the refactor.

<details><summary>Hints</summary>

- One `moved { from = module.svc  to = module.service }` moves every resource in every instance ([Module 06](../06-modules/06-modules.md#refactoring-into-modules-with-moved)).
- `removed { from = local_file.legacy_hosts  lifecycle { destroy = false } }` forgets without deleting ([Module 05](../05-state-management/05-state-management.md#the-removed-block), [Module 12](../12-advanced-patterns/12-advanced-patterns.md#refactoring-with-moved-and-removed)).
- If your plan shows `random_id ... must be replaced`, stop. A `moved` block is missing or has a typo, and applying it would give every service a new id.
- Keep the blocks until every state that could still hold the old addresses has been applied, including any copies other people have.

</details>

### Milestone 7 — A test suite

**Goal.** Fast, mocked unit tests for the logic, and one real integration run.

**Requirements.**

- `tests/unit.tftest.hcl`: `mock_provider "local"` and `"random"` (with a `mock_resource "random_id"` default). At least:
  - one module instance per service; endpoints in the right format;
  - optional attributes get their defaults;
  - `override_resource` pins one service's id;
  - the debug dump exists only when enabled;
  - `expect_failures` for duplicate ports, an unknown environment, the prod replica precondition, and the module's name validation;
  - an oversized dev fleet only warns (`expect_failures = [check.fleet_capacity]`).
- `tests/integration.tftest.hcl`: real providers, writing to `/tmp`. Apply staging, check the files on disk, then apply a new release and assert that deployments changed but ids did not.

**Acceptance criteria.**

```bash
tofu init -var-file=env/dev.tfvars
tofu test -var-file=env/dev.tfvars
```

```
tests/integration.tftest.hcl... pass
  run "apply_staging"... pass
  run "new_release_replaces_deployments_but_keeps_ids"... pass
tests/unit.tftest.hcl... pass
  run "renders_one_module_instance_per_service"... pass
  run "optional_attributes_get_defaults"... pass
  run "override_pins_one_service_id"... pass
  run "debug_dump_is_disabled_by_default"... pass
  run "debug_dump_can_be_enabled"... pass
  run "duplicate_ports_are_rejected"... pass
  run "unknown_environment_is_rejected"... pass
  run "prod_service_needs_two_replicas"... pass
  run "service_name_is_validated"... pass
  run "oversized_dev_fleet_only_warns"... pass

Success! 12 passed, 0 failed.
```

<details><summary>Hints</summary>

- [Mocks and overrides](../11-testing/11-testing.md#mocks-and-overrides). `override_resource` can target a resource inside a module instance: `module.service["web"].random_id.service`.
- `expect_failures` can only name objects of the module under test. To test the module's own precondition and validation, add a run with `module { source = "./modules/service" }` ([Testing other modules](../11-testing/11-testing.md#testing-other-modules)).
- `run.<name>.<output>` is not allowed in an `assert`. Pass the earlier values in through the run's `variables` block and compare there ([Passing values between runs](../11-testing/11-testing.md#passing-values-between-runs)).
- `tofu test` evaluates the backend block too, so it needs a value for `environment` from the command line (`-var-file`). The test files set their own values in `variables` blocks.
- Every test file must set `state_passphrase`. Tests never touch your real state, so a fake value is fine.

</details>

### Milestone 8 — Policy and CI

**Goal.** Rules the code cannot express (they are about the organisation, not the resource) run as Rego on the plan JSON, locally and in CI.

**Requirements.**

- `policy/*.rego` with Rego v1 syntax, each with a `*_test.rego`:
  - **permissions**: no file or directory mode grants anything to "others";
  - **labels**: `owner` and `cost_center` are set;
  - **releases**: prod runs only `MAJOR.MINOR.PATCH` image tags (no `-rc.1`, no `latest`);
  - **identity**: no plan may delete or replace a `random_id`.
- `scripts/policy-check.sh <env> [-- PLAN_ARGS]`: init, plan to a temporary file, `tofu show -json`, `conftest test`. `set -euo pipefail`, `-h/--help`, clean under `shellcheck`, temporary files deleted on exit.
- `.github/workflows/ci.yml`: `static` (fmt, validate, `conftest verify`, shellcheck), `test` (`tofu test`), and a `plan` matrix over the three environments that runs the policy script. Pin `opentofu/setup-opentofu` to the current major and the conftest download to a checksum. The passphrase comes from a repository secret. Pull requests from forks get no secrets, so an empty `TF_VAR_state_passphrase` would fail `init`: give jobs that never read real state a fake fallback, and skip the `plan` job for fork PRs (`if: github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository`). The workflow must pass `actionlint`.

**Acceptance criteria.**

```bash
conftest verify -p policy
```

```
17 tests, 17 passed, 0 warnings, 0 failures, 0 exceptions, 0 skipped
```

```bash
scripts/policy-check.sh prod
```

```
==> tofu init (prod)
==> tofu plan -out (no extra arguments)
No changes. Your infrastructure matches the configuration.
==> tofu show -json
==> conftest test

4 tests, 4 passed, 0 warnings, 0 failures, 0 exceptions
```

A missing label fails (exit code 1):

```bash
scripts/policy-check.sh prod -- -var 'labels={owner="platform-team"}'
```

```
FAIL - /tmp/tmp.kMLKcf/plan.json - main - var.labels is missing required keys: ["cost_center"]

4 tests, 3 passed, 0 warnings, 1 failure, 0 exceptions
```

A release candidate in prod passes every OpenTofu check and is stopped by policy:

```
Plan: 3 to add, 0 to change, 3 to destroy.
FAIL - /work/rc.json - main - services.api: image_tag "1.4.0-rc.1" is not a release tag (MAJOR.MINOR.PATCH) and may not run in prod

4 tests, 3 passed, 0 warnings, 1 failure, 0 exceptions
```

`actionlint .github/workflows/ci.yml` prints nothing.

<details><summary>Hints</summary>

- [Why test the plan, not the code](../15-security-and-policy/15-security-and-policy.md#why-test-the-plan-not-the-code), [writing Rego](../15-security-and-policy/15-security-and-policy.md#writing-rego-policies) and [`conftest verify`](../15-security-and-policy/15-security-and-policy.md#unit-testing-policies-with-conftest-verify).
- `tofu show -json` on a saved plan also needs `-var-file`, because the backend path and the encryption passphrase come from variables.
- Use `input.variables` for intent (labels, tags) and `input.resource_changes` for effects (deletes, file modes).
- Plan JSON holds every value in clear text. Write it to `mktemp -d` and `trap 'rm -rf "$tmp"' EXIT`.
- GitHub only runs workflows from the repository root's `.github/workflows/`. Inside this course the file is an example; copy `solution/` into a repository of its own to run it ([Module 10](../10-cicd-integration/10-cicd-integration.md#github-actions-workflow), [Hardening CI](../15-security-and-policy/15-security-and-policy.md#hardening-ci)).

</details>

[↑ Back to TOC](#table-of-contents)

---

## Grading Rubric

100 points. A milestone only scores if its acceptance criteria pass; quality points are for how it is done.

| Milestone | Points | Full marks when… |
|---|---:|---|
| 1 — State per environment | 10 | Three state files; a mismatched var file is refused; the choice is justified in writing |
| 2 — Service module | 15 | Typed `optional()` inputs with defaults; validation with helpful messages; outputs used by the root; deterministic templates |
| 3 — Fleet and deployments | 15 | Release bump replaces only deployments (plus inventory); a port change touches one service; debug dump via `enabled` |
| 4 — Guard rails | 15 | Each failure shows your message; checks warn instead of block; prod-only `prevent_destroy` |
| 5 — Encryption | 10 | All three states encrypted; `enforced = true`; no passphrase in Git, history included |
| 6 — Refactor | 10 | `0 to add, 0 to change, 0 to destroy, 1 to forget` in every environment; ids unchanged; `hosts` kept |
| 7 — Tests | 15 | Unit tests are mocked and fast; every guard rail has an `expect_failures` test; one real integration run |
| 8 — Policy and CI | 10 | Policies have tests; script is shellcheck-clean; workflow passes actionlint; tools pinned |

Deductions: −5 for each `tofu fmt -check` failure, secret in Git, or hand edit of state.

| Score | Grade |
|---|---|
| 90–100 | Distinction: ready to run this for a team |
| 75–89 | Merit |
| 60–74 | Pass |
| < 60 | Not yet: revisit the linked modules and try again |

[↑ Back to TOC](#table-of-contents)

---

## Stretch Goals

None of these are graded. Pick the ones that match your real work.

1. **Remote backend.** Move state to an S3-compatible bucket with `use_lockfile = true` and `key = "platform/${var.environment}.tfstate"`. MinIO in a rootless Podman container is enough ([Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md#s3-compatible-stores)). Migrate the encrypted states with `tofu init -migrate-state`. CI plans then show real diffs instead of "create everything".
2. **Policy as a merge gate.** Post the `conftest` result as a pull-request comment, and make the `plan` jobs required status checks. Add an `exceptions` rule for a documented, time-limited waiver (for example, an `-rc` tag in prod until a given `yyyy-MM-dd`).
3. **Drift job.** A scheduled workflow that runs `tofu plan -refresh-only -detailed-exitcode` per environment and opens an issue on exit code 2. Test it by editing `output/dev/api/service.conf` by hand ([Module 10](../10-cicd-integration/10-cicd-integration.md#drift-detection-jobs)).
4. **Publish the module.** Move `modules/service` to its own repository, tag `v1.0.0`, and consume it with a Git source and a pinned ref ([Module 06](../06-modules/06-modules.md#publishing-modules)).
5. **Key rotation.** Rotate the passphrase with a second `pbkdf2` key provider and `fallback` ([Module 15](../15-security-and-policy/15-security-and-policy.md#walkthrough-migrate-in-rotate-migrate-out)), then move the key out of the code into `TF_ENCRYPTION`.
6. **Healthcheck.** Run the [Module 13](../13-healthcheck/13-healthcheck.md) healthcheck against your project and fix what it reports.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. Why does the solution choose state files selected by a variable over CLI workspaces, even though all environments share the same code?
   <details><summary>Answer</summary>The environment is explicit on every command (<code>-var-file=env/prod.tfvars</code>), so there is no hidden "currently selected" workspace to get wrong, and a mismatch between the initialised backend and the var file stops the run. Each environment can later move to its own backend and credentials, and one variable names the environment everywhere.</details>

2. A new release should redeploy every service but keep every service id. Which mechanisms make that happen?
   <details><summary>Answer</summary><code>terraform_data.deployment</code> has <code>triggers_replace = [var.release]</code>, so a new release replaces it. <code>random_id.service</code> does not depend on the release at all, so it stays. The integration test proves both with <code>run.apply_staging</code> values passed into the next run.</details>

3. You remove `worker` from `env/prod.tfvars` and the plan fails with "local.is_prod will be known only after apply". Why, and what is the safe way forward?
   <details><summary>Answer</summary>The module instance no longer exists, so its locals cannot be evaluated, and OpenTofu cannot decide whether the dynamic <code>prevent_destroy</code> applies. This happens in every environment, dev included, not only in prod. That is the guard rail working. Release the identity on purpose with <code>tofu state rm 'module.service["worker"].random_id.service'</code> after review; then the plan only destroys the config and deployment marker.</details>

4. During the encryption migration you apply dev and prod but forget staging, then set `enforced = true`. What happens next time someone plans staging?
   <details><summary>Answer</summary>Staging's state is still plain JSON. Without the <code>unencrypted</code> fallback, and with <code>enforced = true</code>, OpenTofu refuses to read it. Put the fallback back temporarily, apply staging, then remove it again.</details>

5. What would you see in the Milestone 6 plan if the `moved` block for the module were missing, and why is that dangerous?
   <details><summary>Answer</summary>Every resource under <code>module.svc</code> would be destroyed and recreated under <code>module.service</code>, including <code>random_id.service</code>. Every service would get a new id, breaking anything that stored the old one. On 1.13.12 the plan (<code>Plan: 10 to add, 0 to change, 10 to destroy.</code>) goes through in <strong>every</strong> environment, prod included: <code>prevent_destroy</code> belongs to the configuration, and <code>module.svc</code> no longer has any, so there is nothing to evaluate. Only the <code>moved</code> block, and reading the plan, protect you here.</details>

6. Why can't the `releases` rule be a variable validation?
   <details><summary>Answer</summary>It could be written as one, but it is an organisational rule that changes on a different schedule from the code and applies to every repository. As Rego on the plan JSON, the platform team owns it in one place, it has its own tests, and it can have documented exceptions. Validation is for "this input can never work"; policy is for "we don't allow this here".</details>

7. Why does `scripts/policy-check.sh` pass `-var-file` to `tofu show -json`?
   <details><summary>Answer</summary>Reading a saved plan needs the backend configuration and the encryption keys, and both come from variables (<code>environment</code>, <code>state_passphrase</code>) that are evaluated early. Without them, <code>tofu show</code> cannot compute the static values.</details>

8. A unit test needs to assert that the service module's prod precondition fires. Why can't the root-module test say `expect_failures = [module.service["api"].local_file.config]`?
   <details><summary>Answer</summary><code>expect_failures</code> can only reference checkable objects of the module under test. The run has to test the child module directly with <code>module { source = "./modules/service" }</code>, and then <code>expect_failures = [local_file.config]</code> works.</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu documentation](https://opentofu.org/docs/) — the language and CLI reference behind every milestone
- [State and plan encryption](https://opentofu.org/docs/language/state/encryption/) — key providers, methods, `fallback` and `enforced`
- [Refactoring](https://opentofu.org/docs/language/modules/develop/refactoring/) — `moved` and `removed` blocks
- [The `tofu test` command](https://opentofu.org/docs/cli/commands/test/) — mocks, overrides and `expect_failures`
- [Conftest](https://www.conftest.dev/) and the [Rego language reference](https://www.openpolicyagent.org/docs/latest/policy-language/)
- [opentofu/setup-opentofu](https://github.com/opentofu/setup-opentofu) — the GitHub Action used in the CI workflow
- [actionlint](https://github.com/rhysd/actionlint) — static checks for GitHub Actions workflows

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Milestone | What you practised | Key feature |
|---|---|---|
| 1 | Separate state per environment, chosen explicitly | Early evaluation in `backend`, `const` variables |
| 2 | Reusable module with a typed contract | `optional()` attributes, validation, `templatefile()` |
| 3 | Fleet-wide outputs and change propagation | `for_each` on modules, `terraform_data`, `replace_triggered_by`, `enabled` |
| 4 | Failing early, warning softly, protecting prod | Pre/postconditions, `check`, dynamic `prevent_destroy` |
| 5 | Encrypting live state without downtime | `pbkdf2` + `aes_gcm`, `fallback`, `enforced` |
| 6 | Renaming and retiring without destroys | `moved`, `removed` with `destroy = false` |
| 7 | Proving behaviour cheaply | `mock_provider`, `override_resource`, `expect_failures`, run chaining |
| 8 | Organisational rules and automation | Rego on plan JSON, `conftest verify`, GitHub Actions |

[↑ Back to TOC](#table-of-contents)

---

## Course Complete — Where Next

You have finished **OpenTofu: Beginner to Advanced**. You can now design, build, test, secure, refactor and ship an OpenTofu codebase, and explain the choices behind it.

Where to go from here:

- **Back to the course overview:** [README](../../README.md). Revisit any module, or use the [glossary](../../GLOSSARY.md) as a reference.
- **Find providers and modules:** the [OpenTofu Registry search](https://search.opentofu.org/).
- **Stay current:** the [OpenTofu blog](https://opentofu.org/blog/) announces releases. Read the upgrade notes of each one before you upgrade ([Module 17](../17-whats-new-and-upgrades/17-whats-new-and-upgrades.md)).
- **Get involved:** OpenTofu is developed in the open at [github.com/opentofu/opentofu](https://github.com/opentofu/opentofu). Issues, RFCs and pull requests are welcome.
- **Do it for real:** take the stretch goals above into your own environment, starting with a remote backend and policy as a merge gate.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
