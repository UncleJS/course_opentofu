<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 14 — Troubleshooting

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Intermediate-yellow?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-75%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

> Diagnose and fix the most common OpenTofu errors, from syntax mistakes to stale plans and stuck locks, using a set of deliberately broken configurations.

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [A Troubleshooting Method](#a-troubleshooting-method)
- [Reading Error Messages](#reading-error-messages)
- [Broken Config Catalogue](#broken-config-catalogue)
- [Error → Cause → Fix Reference](#error--cause--fix-reference)
- [State Recovery](#state-recovery)
  - [Stuck state lock](#stuck-state-lock)
  - [Corrupted or lost state](#corrupted-or-lost-state)
  - [Resource deleted outside OpenTofu](#resource-deleted-outside-opentofu)
  - [Resource created outside OpenTofu](#resource-created-outside-opentofu)
  - [Crash during apply](#crash-during-apply)
- [Saved plan is stale](#saved-plan-is-stale)
- [Provider and Init Failures](#provider-and-init-failures)
  - [Failed to query available provider packages](#failed-to-query-available-provider-packages)
  - [Lock file mismatch](#lock-file-mismatch)
  - [Plugin did not respond](#plugin-did-not-respond)
  - [Unsupported block type after an upgrade or downgrade](#unsupported-block-type-after-an-upgrade-or-downgrade)
  - [Backend changes](#backend-changes)
- [Debugging Tools](#debugging-tools)
  - [Detailed logs: `TF_LOG`](#detailed-logs-tf_log)
  - [Ask OpenTofu directly: `tofu console`](#ask-opentofu-directly-tofu-console)
  - [Inspect a plan as JSON](#inspect-a-plan-as-json)
  - [Narrow the scope](#narrow-the-scope)
  - [Graph the dependencies](#graph-the-dependencies)
- [Exercises](#exercises)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Core Course Complete — Where Next](#core-course-complete--where-next)
- [Next Module →](#next-module-)

---

## Overview

Every OpenTofu user hits errors. The good news is that OpenTofu's errors are precise: they name the file, the line, the expression and usually the fix. This module teaches a repeatable method for reading them, then gives you eleven deliberately broken configurations (plus a stale-plan demo) to practise on. Every error shown in this module was captured by running the examples with OpenTofu 1.13.12.

### Learning objectives

By the end of this module you will be able to:

- Tell which stage (`init`, `validate`, `plan`, `apply`) an error belongs to, and what that says about its cause
- Read an OpenTofu diagnostic: summary, source location, value annotations and detail text
- Fix reference, type, cycle, `count`/`for_each`, provider-alias, backend and lock-file errors
- Recover from a stuck lock, a corrupted state file, a stale saved plan and drift
- Use `TF_LOG`, `tofu console`, `tofu graph` and `tofu show -json` to dig deeper

### Prerequisites

- Modules 01–09 (core language, state, modules, backends), and ideally 10–13
- OpenTofu **1.13** (`tofu version`)
- No cloud account: every example uses the `local`, `random` and built-in `terraform` providers

[↑ Back to TOC](#table-of-contents)

---

## A Troubleshooting Method

The first question is not "what does the error say?" but "**which command failed?**". Each stage checks more than the one before it, so the stage narrows the cause down a lot.

| Stage | What it checks | Typical errors |
|---|---|---|
| `tofu init` | Static config syntax, backend, provider and module installation, lock file | Invalid default, `count`+`for_each`, backend errors, provider resolution |
| `tofu validate` | References, types and schema, **without** variable values or remote calls (needs `init` first) | Unsupported attribute, missing argument, cycles, unknown provider alias |
| `tofu plan` | Variable values, refresh against real infrastructure, expansion of `count`/`for_each` | Missing variable, unknown `for_each` keys, provider API errors, drift |
| `tofu apply` | The real API calls, plus a check that the saved plan still matches the state | API/permission errors, stale plan, "inconsistent final plan" |

```mermaid
flowchart TD
    start([A tofu command failed]) --> stage{Which command?}
    stage -->|init| init{Error mentions...}
    init -->|"backend / state file"| be["Check the backend block and credentials<br/>see 06-bad-backend"]
    init -->|"provider packages / lock file"| prov["Check required_providers, the registry and .terraform.lock.hcl<br/>see 10-lock-file-mismatch"]
    init -->|"variable default / count / for_each"| static["Static config error: fix the HCL<br/>see 04 and 05"]
    stage -->|validate| val{Error mentions...}
    val -->|"Unsupported attribute / argument"| ref["Typo or wrong schema: read the 'Did you mean'<br/>see 01 and 11"]
    val -->|Cycle| cyc["Remove the unnecessary dependency<br/>see 02"]
    val -->|"Provider configuration not present"| alias["Declare the provider alias<br/>see 09"]
    val -->|"sensitive value"| sens["Iterate over non-sensitive keys<br/>see 08"]
    stage -->|plan| plan{Error mentions...}
    plan -->|"No value for required variable"| var["Pass -var, -var-file or TF_VAR_name<br/>see 03"]
    plan -->|"cannot be determined until apply"| unk["Use static keys, or -exclude then apply twice<br/>see 07"]
    plan -->|"state lock"| lock["Wait, use -lock-timeout, or force-unlock"]
    plan -->|"unexpected diff, no error"| drift["Drift: refresh-only plan, TF_LOG, tofu console"]
    stage -->|apply| app{Error mentions...}
    app -->|"Saved plan is stale"| stale["Plan again and apply the new plan"]
    app -->|"provider API error"| api["Read the provider detail: permissions, quotas, names"]
    app -->|"inconsistent final plan / panic"| bug["Provider or OpenTofu bug: upgrade, report with TF_LOG=TRACE"]
```

**Always start with:**

```bash
tofu fmt -check -recursive   # formatting only; cheap and catches stray braces
tofu init -input=false       # installs providers, configures the backend
tofu validate                # references and types, no credentials needed
tofu plan -input=false       # the full picture; -input=false never hangs on a prompt
```

[↑ Back to TOC](#table-of-contents)

---

## Reading Error Messages

This is the real output of `tofu validate` in `examples/broken/01-typo-reference`:

```text
╷
│ Error: Unsupported attribute
│ 
│   on main.tf line 18, in resource "local_file" "copy":
│   18:   content = local_file.source.contnet
│ 
│ This object has no argument, nested block, or exported attribute named
│ "contnet". Did you mean "content"?
╵
```

| Part | Meaning |
|---|---|
| `Error: Unsupported attribute` | The **summary**: the category of problem. Search the docs and issue trackers for this text. |
| `on main.tf line 18, in resource "local_file" "copy"` | The **subject**: file, line and the enclosing block |
| `18:   content = …` | The **source snippet**. In a terminal the bad expression is underlined. |
| The paragraph at the bottom | The **detail**: why, and often the fix ("Did you mean …?") |

Some errors also show the **values** OpenTofu had when it failed, under a `├────` line. This is from `07-unknown-for-each-keys`:

```text
│   on main.tf line 17, in resource "local_file" "per_pet":
│   17:   for_each = toset(random_pet.name[*].id)
│     ├────────────────
│     │ random_pet.name is tuple with 2 elements
```

**Tips:**

- The line number is reliable. Go there first.
- When several errors appear, fix the **first** one first; later errors are often knock-on effects.
- `Warning:` lines don't fail the run, but read them: an "Automatically-inferred provider dependency" warning, for example, usually explains the error that follows.
- In CI, add `-no-color` so logs don't fill with escape codes. `-compact-warnings` shortens warnings, and `-consolidate-errors` groups repeated errors.
- For tooling, `tofu validate -json` and `tofu plan -json` emit diagnostics as JSON with the same file, line and detail fields.

[↑ Back to TOC](#table-of-contents)

---

## Broken Config Catalogue

Eleven deliberately broken configurations live in [`examples/broken/`](examples/broken/). Each has a `README.md` with the real error, the cause and the fix; fixed versions are in [`solutions/`](solutions/). "Stage" is the first command that fails when you run `init`, then `validate`, then `plan -input=false`.

| Directory | Bug | Stage | Real error summary |
|---|---|---|---|
| [`01-typo-reference/`](examples/broken/01-typo-reference/) | Attribute name typo | validate | `Unsupported attribute` … `Did you mean "content"?` |
| [`02-circular-dependency/`](examples/broken/02-circular-dependency/) | `depends_on` in both directions | validate | `Error: Cycle: terraform_data.b, terraform_data.a` |
| [`03-missing-required/`](examples/broken/03-missing-required/) | Required variable not supplied | plan | `No value for required variable` |
| [`04-type-mismatch/`](examples/broken/04-type-mismatch/) | `"three"` as a `number` default | init | `Invalid default value for variable` |
| [`05-invalid-count/`](examples/broken/05-invalid-count/) | `count` and `for_each` together | init | `Invalid combination of "count" and "for_each"` |
| [`06-bad-backend/`](examples/broken/06-bad-backend/) | Local backend `path` is a directory | init | `Failed to read state file` … `is a directory` |
| [`07-unknown-for-each-keys/`](examples/broken/07-unknown-for-each-keys/) | `for_each` keys known only after apply | plan | `Invalid for_each argument` … `cannot be determined until apply` |
| [`08-sensitive-for-each/`](examples/broken/08-sensitive-for-each/) | Sensitive map used as `for_each` | validate | `Invalid for_each argument` … `has a sensitive value` |
| [`09-missing-provider-alias/`](examples/broken/09-missing-provider-alias/) | `provider = local.backup` with no such alias | validate | `Provider configuration not present` |
| [`10-lock-file-mismatch/`](examples/broken/10-lock-file-mismatch/) | Lock file pins a version the constraint excludes | init | `Failed to resolve provider packages` |
| [`11-missing-argument/`](examples/broken/11-missing-argument/) | Required resource argument missing | validate | `Missing required argument` |
| [`stale-plan/`](examples/stale-plan/) | Saved plan applied after the state changed | apply | `Saved plan is stale` |

Two details that surprise people:

- `04` and `05` fail at **`init`**, not `validate`. `init` must parse the whole configuration to work out which providers and modules to install, so static errors in variable declarations and meta-arguments stop it early.
- `09`'s message talks about a configuration that "has been removed", although it never existed. OpenTofu uses the same diagnostic for both cases; what matters is that the provider configuration the resource asks for is missing.

See [Exercises](#exercises) for the guided fixes.

[↑ Back to TOC](#table-of-contents)

---

## Error → Cause → Fix Reference

A quick lookup table. The first column is the text to search for in your output.

| Error text | Likely cause | Fix |
|---|---|---|
| `Unsupported attribute` / `Unsupported argument` | Typo, or an attribute that this provider version doesn't have | Follow "Did you mean"; check the provider docs for your locked version |
| `Reference to undeclared resource` | Wrong resource name, or the resource is in another module | Fix the name; read values from child modules through their outputs |
| `Missing required argument` | A required argument is not set | Add it (see `11-missing-argument`) |
| `Unsupported block type` | Typo (`lifecycel`), or a block your OpenTofu version doesn't know, often after copying newer examples | Fix the spelling; check the `language { compatible_with }` block and run `tofu version` |
| `Error: Cycle: …` | Two objects depend on each other, often through an unnecessary `depends_on` | Remove the extra edge; use `tofu graph` to see the dependency chain |
| `No value for required variable` | Variable without default not supplied (and `-input=false`) | `-var`, `-var-file`, `TF_VAR_name`, or a default |
| `Invalid value for input variable` | A `-var`/tfvars value doesn't match the variable's `type` or fails a `validation` block | Fix the value; read the `validation` error message |
| `Invalid for_each argument` … `cannot be determined until apply` | Keys come from apply-time attributes | Use static keys with apply-time **values**, or `-exclude=ADDR` and apply twice |
| `Invalid for_each argument` … `sensitive value` | A sensitive value would become an instance key | Iterate over `nonsensitive(keys(…))`; never use secrets as keys |
| `Provider configuration not present` | A resource or module refers to a provider alias that isn't configured | Add the `provider` block with that `alias`, or pass it via `providers = {}` |
| `Failed to query available provider packages` | Missing `required_providers` entry (OpenTofu guessed `hashicorp/<name>`), no network, wrong `source` | Declare `source = "namespace/name"`; check proxy (`HTTPS_PROXY`) or use a mirror |
| `Failed to resolve provider packages` … `locked provider` | Constraint changed but the lock file still pins the old version | `tofu init -upgrade`, then commit the updated `.terraform.lock.hcl` |
| `Error acquiring the state lock` | Another run holds the lock, or a crashed run left it behind | Wait, retry with `-lock-timeout=5m`, or `force-unlock` when you are sure |
| `Saved plan is stale` | The state changed between `plan -out` and `apply` | Run `plan -out` again and apply the new file |
| `Backend initialization required` / `Backend configuration changed` | Backend block edited since the last `init` | `tofu init -migrate-state` (move the state) or `-reconfigure` (start fresh) |
| `Provider produced inconsistent final plan` / `inconsistent result after apply` | Provider bug: the result differs from what it planned | Upgrade the provider; re-run `apply`; report it with a `TF_LOG=TRACE` log |
| `Plugin did not respond` / `The plugin encountered an error` | The provider process crashed or was killed (panic, out of memory, binary for the wrong CPU architecture) | Read the provider's panic output above the error; check the platforms in `.terraform.lock.hcl`; upgrade the provider |
| A provider moved namespaces (e.g. after a fork) | State still records the old source address | `tofu state replace-provider OLD NEW` |

[↑ Back to TOC](#table-of-contents)

---

## State Recovery

### Stuck state lock

This is what a second command sees while another `apply` holds the lock (real output, local backend):

```text
│ Error: Error acquiring the state lock
│ 
│ Error message: resource temporarily unavailable
│ Lock Info:
│   ID:        6154bdb4-a828-7128-1594-8d81c4773476
│   Path:      terraform.tfstate
│   Operation: OperationTypeApply
│   Who:       root@cc3cb432638a
│   Version:   1.13.12
```

1. **Find out who holds it.** `Who` and `Operation` tell you which person or pipeline. If that run is still going, wait.
2. **Wait automatically.** `-lock-timeout=5m` makes `plan`/`apply` retry instead of failing at once. Use it in CI, where two jobs can overlap.
3. **Only if the holder is definitely dead**, remove the lock with its ID:

```bash
tofu force-unlock 6154bdb4-a828-7128-1594-8d81c4773476
```

> **Warning:** forcing the lock open while an apply is still running lets two writers corrupt the state. Never use `-lock=false` as a workaround. With the local backend the lock is an OS file lock that disappears when the process exits ("Local state files cannot be unlocked by another process"), so `force-unlock` is mainly for remote backends (S3 lock files, PostgreSQL, HTTP and so on).

### Corrupted or lost state

```bash
# 1. Take a copy of whatever is there now, before touching anything
tofu state pull > "state-backup-$(date +%Y-%m-%d_%H-%M-%S).json"

# 2a. Local backend: OpenTofu keeps the previous version next to the state
cp terraform.tfstate.backup terraform.tfstate
tofu state list              # check

# 2b. Remote backend: restore an older object version from the backend
#     (S3/GCS object versioning, Azure blob snapshots), then
tofu state push restored.tfstate   # refuses if lineage/serial look wrong; read the message before using -force
```

Turn on versioning for your state bucket **before** you need it (see [Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md)). If the state is encrypted (OpenTofu state encryption), a "corrupt" state is sometimes just a missing or wrong key: check the `encryption` block and key provider settings before restoring anything.

### Resource deleted outside OpenTofu

You don't need `tofu state rm`. During `plan`, OpenTofu refreshes every object. When the provider reports that it no longer exists, OpenTofu drops it from the refreshed state and plans to create it again. Real output after deleting the file behind a `local_file` by hand:

```text
local_file.note: Refreshing state... [id=55ca6286e3e4f4fba5d0448333fa99fc5a404a73]
…
  # local_file.note will be created
  + resource "local_file" "note" {
```

- If you **want** it back, just `tofu apply`.
- If you **don't** want it back, delete its block from the configuration and apply.
- To only update the state to match reality without changing anything, use `tofu apply -refresh-only`.

`tofu state rm` is for the opposite case: the object still exists, but you want OpenTofu to stop managing it. A `removed` block with `lifecycle { destroy = false }` ([Module 12](../12-advanced-patterns/12-advanced-patterns.md)) does the same thing declaratively and shows up in code review.

### Resource created outside OpenTofu

Use an `import` block (covered in [Module 12](../12-advanced-patterns/12-advanced-patterns.md)):

```hcl
import {
  to = local_file.existing
  id = "/tmp/already-there.txt"
}
```

```bash
tofu plan -generate-config-out=generated.tf   # optional: write the resource block for you
tofu apply                                     # records the object in state
```

The import happens during apply, together with any other changes the plan shows. Afterwards you may delete the `import` block or keep it as a record; an import that has already happened is a no-op.

### Crash during apply

If OpenTofu itself panics, it prints the Go stack trace and asks you to report it. Since 1.13 it also writes **`errored.tfstate`**, a partial state with whatever it managed to record. If OpenTofu cannot save the state to the backend after an apply (for example because the network went down), it writes `errored.tfstate` as well. In both cases:

```bash
tofu state push errored.tfstate   # once the backend is reachable again; review the file first
tofu plan                         # see what still needs to converge
```

[↑ Back to TOC](#table-of-contents)

---

## Saved plan is stale

A saved plan (`tofu plan -out=…`) records the state lineage and serial it was computed from. If anything changes that state before you apply the plan, OpenTofu refuses:

```text
╷
│ Error: Saved plan is stale
│ 
│ The given plan file can no longer be applied because the state was changed
│ by another operation after the plan was created.
╵
```

[`examples/stale-plan/demo.sh`](examples/stale-plan/) reproduces this step by step. The only safe fix is to **plan again** and review the new plan. Prevent it in CI by running plan and apply in one pipeline, keeping the gap short, and serialising runs per state ([Module 10](../10-cicd-integration/10-cicd-integration.md)).

[↑ Back to TOC](#table-of-contents)

---

## Provider and Init Failures

### Failed to query available provider packages

The most common cause is not the network but a **missing `required_providers` entry**. OpenTofu then guesses `hashicorp/<prefix>` from the resource type name, and for third-party providers that guess is wrong. Real output for a resource `acmecorp_widget` with no `required_providers`:

```text
│ Warning: Automatically-inferred provider dependency
│ …OpenTofu therefore guessed that you intended to
│ use hashicorp/acmecorp, but that provider does not exist.
…
│ Error: Failed to query available provider packages
│ 
│ Could not retrieve the list of available versions for provider
│ hashicorp/acmecorp: provider registry registry.opentofu.org does not have a
│ provider named registry.opentofu.org/hashicorp/acmecorp
```

> **Gotcha:** if a provider with the guessed name happens to exist under `hashicorp/`, `init` **succeeds** and silently installs that one. Always declare `source` for every provider, in every module. `tofu providers` shows which module requires what.

| Cause | Fix |
|---|---|
| No `required_providers` entry | Add `source = "namespace/name"` and a `version` constraint |
| No internet access / air-gapped | Configure a mirror in the CLI config (`provider_installation { filesystem_mirror { … } }`) or use `tofu init -plugin-dir=DIR`; build the mirror with `tofu providers mirror` |
| Corporate proxy | Set `HTTPS_PROXY` (and `NO_PROXY`) |
| Typo in `source` | Compare with the provider's registry page |

### Lock file mismatch

`.terraform.lock.hcl` records the exact provider versions and checksums. Commit it. When you change a `version` constraint so that the locked version no longer fits, `init` stops (see `10-lock-file-mismatch`):

```text
│ Error: Failed to resolve provider packages
│ 
│ Could not resolve provider hashicorp/random: locked provider
│ registry.opentofu.org/hashicorp/random 3.6.0 does not match configured
│ version constraint ~> 3.7; must use tofu init -upgrade to allow selection
│ of new versions
```

Fix it with `tofu init -upgrade` and commit the updated lock file. **Don't delete the lock file** to "fix" init errors: you would silently move every provider to its newest allowed version and throw away the checksums that protect you from tampered downloads. If teammates use other operating systems or CPU types, record their checksums too:

```bash
tofu providers lock -platform=linux_amd64 -platform=linux_arm64 -platform=darwin_arm64
```

### Plugin did not respond

This means the provider **process** stopped answering: it crashed (look for a `panic:` stack trace above the error), was killed (often out of memory on small CI runners), or is a binary for the wrong CPU architecture. Re-run with `TF_LOG_PROVIDER=DEBUG` to see the provider's side, check the platforms recorded in the lock file, and try the newest patch release of the provider. Deleting `.terraform/` and running `tofu init` again only helps if the cached binary is damaged.

### Unsupported block type after an upgrade or downgrade

If a teammate uses a newer OpenTofu feature (for example the `enabled` meta-argument or an `ephemeral` block) and you run an older binary, you get `Unsupported block type` or `Unsupported argument`. Real output for a misspelt block, which looks exactly the same:

```text
│ Error: Unsupported block type
│ 
│   on main.tf line 2, in resource "terraform_data" "x":
│    2:   lifecycel {
│ 
│ Blocks of type "lifecycel" are not expected here.
```

Declare `language { compatible_with { opentofu = ">= 1.13.0" } }` so a version mismatch is reported clearly instead (`required_version` in a `.tf` file is ignored since OpenTofu 1.12; see [Module 02](../02-installation/02-installation.md#declaring-the-opentofu-version)), and pin the OpenTofu version in CI (Module 10).

### Backend changes

| Message | Fix |
|---|---|
| `Backend initialization required` | Run `tofu init` |
| `Backend configuration changed` | `tofu init -migrate-state` to move the existing state to the new backend, or `-reconfigure` to use the new one without migrating |
| `Error refreshing state` / `Failed to read state file` | The backend location is wrong or unreadable (see `06-bad-backend`), or credentials/permissions are missing |

[↑ Back to TOC](#table-of-contents)

---

## Debugging Tools

### Detailed logs: `TF_LOG`

```bash
# Levels: TRACE, DEBUG, INFO, WARN, ERROR
TF_LOG=DEBUG TF_LOG_PATH=./tofu-debug.txt tofu plan
grep -E "\[(ERROR|WARN)\]|panic" tofu-debug.txt
```

```bash
TF_LOG_CORE=INFO tofu plan       # OpenTofu core only
TF_LOG_PROVIDER=DEBUG tofu plan  # provider plugins only (API requests appear here)
```

A debug log starts like this (real output):

```text
2026-12-19T06:59:32.459Z [INFO]  OpenTofu version: 1.13.12
2026-12-19T06:59:32.459Z [DEBUG] This is an official build of OpenTofu
```

> **Warning:** `DEBUG` and `TRACE` logs can contain secrets (provider credentials, API responses, sensitive values). Don't paste them into public issues without redacting them, and don't upload them as CI artifacts.

### Ask OpenTofu directly: `tofu console`

```bash
echo 'local_file.note.filename' | tofu console
# "/tmp/probe/note.txt"
```

The console evaluates any expression against the current configuration and state, which is much faster than adding temporary outputs. Try `type(var.x)`, `keys(var.map)`, `[for k, v in var.map : k]`, or a function call such as `tonumber("three")` to see its error.

### Inspect a plan as JSON

```bash
tofu plan -out=tfplan
tofu show -json tfplan | jq '.resource_changes[] | select(.change.actions != ["no-op"]) | {address, actions: .change.actions}'
```

`tofu show -json` prints sensitive values in clear text, so treat the output like a secret. To summarise a configuration without making a plan, use `tofu show -json -config` (OpenTofu 1.11+).

### Narrow the scope

```bash
tofu plan -target=local_file.copy        # only this object and what it depends on
tofu plan -exclude=local_file.per_pet    # everything except this object (and what depends on it)
tofu plan -refresh=false                 # skip refresh (fast, but hides drift)
tofu apply -refresh-only                 # only update state to match reality
```

`-target` and `-exclude` are for debugging and recovery, not everyday use: the result is a partial plan.

### Graph the dependencies

```bash
tofu graph > graph.dot
tofu graph | dot -Tsvg > graph.svg   # needs Graphviz installed
```

The DOT output lists every resource and provider node and the edges between them, which helps when you are hunting a cycle.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Each exercise is one broken configuration. Read the error, find the cause, fix it, and run the stage again until `tofu plan -input=false` succeeds. Fixed versions are in [`solutions/exN/`](solutions/).

| # | Directory | Run | Hint |
|---|---|---|---|
| 1 | `examples/broken/01-typo-reference` | `tofu init && tofu validate` | Follow "Did you mean". |
| 2 | `examples/broken/02-circular-dependency` | `tofu init && tofu validate` | One `depends_on` is unnecessary. |
| 3 | `examples/broken/03-missing-required` | `tofu init && tofu plan -input=false` | Add a default **or** pass `-var="owner_team=platform"`. Without `-input=false`, `plan` would prompt you instead. |
| 4 | `examples/broken/04-type-mismatch` | `tofu init` | The default must be a number. |
| 5 | `examples/broken/05-invalid-count` | `tofu init` | Keep only one of `count` / `for_each`. |
| 6 | `examples/broken/06-bad-backend` | `tofu init` | `path` must name a file. After fixing it, run `tofu init -reconfigure`. |
| 7 | `examples/broken/07-unknown-for-each-keys` | `tofu init && tofu plan -input=false` | Make the keys static and keep the pet names as values. Bonus: try the `-exclude` route from the error message. |
| 8 | `examples/broken/08-sensitive-for-each` | `tofu init && tofu validate` | The key names aren't secret; the values are. |
| 9 | `examples/broken/09-missing-provider-alias` | `tofu init && tofu validate` | Declare the alias the resource asks for. |
| 10 | `examples/broken/10-lock-file-mismatch` | `tofu init` | Do what the error says, then look at what changed in `.terraform.lock.hcl` (`git diff`). |
| 11 | `examples/broken/11-missing-argument` | `tofu init && tofu validate` | Look up the `local_file` schema. |
| 12 | `examples/stale-plan` | `./demo.sh` | Read the script, then explain in one sentence why OpenTofu refused the old plan. |

All configs write only under `/tmp/tofu-broken-NN/` (the stale-plan demo only uses `random_pet`). When you have fixed one, finish with `tofu apply` and `tofu destroy` to prove it works end to end.

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. `tofu init` fails with `Invalid default value for variable`. Why does `init`, not `validate`, report this?

<details><summary>Answer</summary>

`init` parses and statically checks the whole configuration so it can work out which providers and modules to install. Static errors in declarations (variable defaults, `count` + `for_each`) are found during that parse, before `validate` ever runs.

</details>

2. A resource you manage was deleted by hand in the cloud console. Do you need `tofu state rm`?

<details><summary>Answer</summary>

No. The refresh during `plan` notices the object is gone and plans to create it again. Run `tofu apply` to recreate it, or remove it from the configuration if you no longer want it. `state rm` is for objects that still exist but should no longer be managed.

</details>

3. `for_each = toset(random_pet.name[*].id)` fails with "cannot be determined until apply". Name two fixes.

<details><summary>Answer</summary>

(a) Use keys known at plan time and put the apply-time values in the map values, e.g. `{ for i, p in random_pet.name : "pet-${i}" => p.id }`. (b) Apply in two steps: `tofu apply -exclude=local_file.per_pet`, then a normal `tofu apply`.

</details>

4. `init` reports that the locked provider version does not match the configured constraint. A teammate suggests deleting `.terraform.lock.hcl`. What should you do instead, and why?

<details><summary>Answer</summary>

Run `tofu init -upgrade` and commit the updated lock file. Deleting the lock file throws away the recorded checksums and lets every provider jump to its newest allowed version without review.

</details>

5. You applied a saved plan and got `Saved plan is stale`. What happened and what is the safe fix?

<details><summary>Answer</summary>

Another operation changed the state after the plan was created, so the plan no longer describes the starting point. Run `tofu plan -out=…` again, review it, and apply the new plan.

</details>

6. When is `tofu force-unlock` safe?

<details><summary>Answer</summary>

Only when you are sure the run that holds the lock is no longer running (it crashed or its runner was killed). Check `Who` and `Operation` in the lock info first. Unlocking while an apply is active can corrupt the state.

</details>

7. `init` fails with `Failed to query available provider packages` for `hashicorp/acmecorp`, but your provider is published as `acme/acmecorp`. What's wrong?

<details><summary>Answer</summary>

The module has no `required_providers` entry for `acmecorp`, so OpenTofu guessed the `hashicorp/` namespace. Add `acmecorp = { source = "acme/acmecorp" }` to `required_providers` in every module that uses it.

</details>

8. Why should you be careful with `TF_LOG=DEBUG` output in CI?

<details><summary>Answer</summary>

Debug and trace logs can contain credentials, API responses and sensitive values. Don't publish them as artifacts or paste them unredacted into issues.

</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu docs: Debugging OpenTofu (`TF_LOG`)](https://opentofu.org/docs/internals/debugging/)
- [OpenTofu docs: `tofu force-unlock`](https://opentofu.org/docs/cli/commands/force-unlock/)
- [OpenTofu docs: State locking](https://opentofu.org/docs/language/state/locking/)
- [OpenTofu docs: `tofu state` commands](https://opentofu.org/docs/cli/commands/state/)
- [OpenTofu docs: Dependency lock file](https://opentofu.org/docs/language/files/dependency-lock/)
- [OpenTofu docs: `tofu console`](https://opentofu.org/docs/cli/commands/console/)
- [OpenTofu GitHub issues](https://github.com/opentofu/opentofu/issues): search the error summary before reporting a bug

[↑ Back to TOC](#table-of-contents)

---

## Summary

- Start with **which command failed**: `init`, `validate`, `plan` and `apply` each check more, so the stage narrows the cause.
- Read the diagnostic top to bottom: summary, file and line, value annotations, detail. Fix the first error first.
- Most `for_each` errors are about keys: they must be known at plan time and must not be sensitive.
- Commit the lock file; fix mismatches with `tofu init -upgrade`, never by deleting it.
- Refresh handles objects deleted outside OpenTofu; `state rm` and `removed` blocks are for objects you want to stop managing.
- Never force an old plan or a lock: plan again, and `force-unlock` only when the holder is dead.
- `TF_LOG`, `tofu console`, `tofu show -json`, `-target`/`-exclude` and `tofu graph` are your deeper tools; keep debug logs private.

[↑ Back to TOC](#table-of-contents)

---

## Core Course Complete — Where Next

You have finished the core course: from your first `tofu init` to CI/CD, testing, advanced patterns, a healthcheck and now troubleshooting. Four extension modules build on it:

| Module | What you will learn |
|---|---|
| [15 — Security & Policy as Code](../15-security-and-policy/15-security-and-policy.md) | State encryption in depth, secrets handling, supply-chain controls, and policy checks on plans with OPA/Conftest, Checkov and Trivy |
| [16 — Migrating from Terraform](../16-migrating-from-terraform/16-migrating-from-terraform.md) | Moving existing Terraform configurations and state to OpenTofu safely |
| [17 — What's New and Upgrading](../17-whats-new-and-upgrades/17-whats-new-and-upgrades.md) | OpenTofu 1.7–1.13 features and how to upgrade between versions |
| [18 — Capstone](../18-capstone/18-capstone.md) | A final project that uses everything, plus a cheat sheet and quizzes |

Other good next steps: browse providers and modules on the [OpenTofu Registry search](https://search.opentofu.org/), and follow the [OpenTofu blog](https://opentofu.org/blog/) for release news.

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 15 — Security & Policy as Code →](../15-security-and-policy/15-security-and-policy.md)**

[↑ Back to TOC](#table-of-contents)


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
