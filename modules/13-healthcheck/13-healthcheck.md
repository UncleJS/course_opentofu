<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 13 — Healthcheck

[![Module](https://img.shields.io/badge/module-13%20of%2018-blue?style=flat-square)](../..)
[![Difficulty](https://img.shields.io/badge/difficulty-Intermediate-yellow?style=flat-square)](../..)
[![Time](https://img.shields.io/badge/time-60%20min-lightgrey?style=flat-square)](../..)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

> Audit an OpenTofu project for correctness, drift, security smells and dependency hygiene, using the built-in CLI and a companion shell script.

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [What is an IaC Healthcheck?](#what-is-an-iac-healthcheck)
- [Built-in Healthcheck Commands](#built-in-healthcheck-commands)
- [The `healthcheck.sh` Script](#the-healthchecksh-script)
  - [What it checks](#what-it-checks)
  - [Real output](#real-output)
  - [How it is built](#how-it-is-built)
- [Security Smell Detection](#security-smell-detection)
- [State Health](#state-health)
  - [Inventory](#inventory)
  - [Drift and orphans](#drift-and-orphans)
  - [Serial and lineage](#serial-and-lineage)
- [Dependency and Version Hygiene](#dependency-and-version-hygiene)
  - [Provider version constraints](#provider-version-constraints)
  - [OpenTofu version constraint](#opentofu-version-constraint)
  - [The lock file](#the-lock-file)
  - [Upgrade providers safely](#upgrade-providers-safely)
- [Integrating into CI](#integrating-into-ci)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Run the healthcheck on another module](#exercise-1--easy-run-the-healthcheck-on-another-module)
  - [Exercise 2 — Medium: Introduce and detect a security smell](#exercise-2--medium-introduce-and-detect-a-security-smell)
  - [Exercise 3 — Hard: Custom healthcheck rule](#exercise-3--hard-custom-healthcheck-rule)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

A healthcheck is a quick, **non-destructive audit** you can run on any OpenTofu directory: is it formatted, does it validate, are versions pinned, are there obvious secrets, and does the real infrastructure still match the code? This module shows the built-in commands that answer those questions and a companion script, [`examples/healthcheck.sh`](examples/healthcheck.sh), that runs them all and prints one report.

### Learning objectives

By the end of this module you will be able to:

- Run the built-in checks (`fmt`, `validate`, `plan -detailed-exitcode`, `providers`, `state`) and interpret their results
- Use `healthcheck.sh` on any module and read its report
- Explain why shell checks are only a first line of defence, and where scanners and policy engines fit
- Keep provider versions and the dependency lock file healthy
- Add your own rule to the script

### Prerequisites

- Modules 01–12
- OpenTofu **1.13**, `bash`, `awk`, `grep`; `jq` and `git` are optional
- No cloud account: the example uses the `local` and `random` providers

[↑ Back to TOC](#table-of-contents)

---

## What is an IaC Healthcheck?

| Question | Checked by |
|---|---|
| Is the code consistently formatted? | `tofu fmt -check` |
| Does the code parse and validate? | `tofu init -backend=false` + `tofu validate` |
| Are OpenTofu and provider versions pinned? | `language { compatible_with }`, `required_providers`, `.terraform.lock.hcl` |
| Are outputs documented? | `description` in every `output` block |
| Are there security anti-patterns? | grep/awk checks here; scanners and policy engines for real projects ([Module 15](../15-security-and-policy/15-security-and-policy.md)) |
| Does reality still match the code? | `tofu plan -detailed-exitcode` |
| What does the state contain? | `tofu state list`, `tofu state pull \| jq` |

Run a healthcheck:

- Before every merge (in CI)
- On a schedule, for drift detection
- After an incident (was something changed by hand?)
- Before an OpenTofu or provider upgrade

[↑ Back to TOC](#table-of-contents)

---

## Built-in Healthcheck Commands

```bash
# 1. Format: non-zero exit if any file is not in canonical format
tofu fmt -check -recursive .

# 2. Validate: syntax, references and types. Needs providers installed,
#    but -backend=false skips the backend, so no credentials are needed.
tofu init -backend=false -input=false
tofu validate

# 3. Drift: needs the real backend (a full `tofu init`) and credentials
tofu plan -detailed-exitcode -input=false
# exit 0 = no changes, 1 = error, 2 = changes pending (drift or new code)

# 4. Inventory: what does OpenTofu manage?
tofu state list

# 5. Providers: which modules require which providers?
tofu providers

# 6. Dependency graph (DOT format; render with Graphviz if installed)
tofu graph > graph.dot
```

> **Note:** under `set -e` (and in most CI shells), exit code 2 from `plan -detailed-exitcode` stops the script. Capture it instead: `rc=0; tofu plan -detailed-exitcode || rc=$?`.

[↑ Back to TOC](#table-of-contents)

---

## The `healthcheck.sh` Script

### What it checks

```bash
cd modules/13-healthcheck/examples
./healthcheck.sh --help
./healthcheck.sh                 # check the current directory
./healthcheck.sh ../../05-state-management/examples
./healthcheck.sh --no-plan DIR   # skip the drift check
```

| Section | Check | Result |
|---|---|---|
| 1. Binary | `tofu` on `PATH`, version (via `jq` when installed) | FAIL aborts |
| 2. Files | `.tf`/`.tofu` files present, `versions.tf` present | FAIL / WARN |
| 3. Format | `tofu fmt -check -recursive`, listing the files to fix | FAIL |
| 4. Validate | `tofu init -backend=false`, then `tofu validate` | FAIL |
| 5. Versions | `language { compatible_with { opentofu } }` (or `required_version` in a `.tofu` file; `required_version` in a `.tf` file only warns: ignored since 1.12), no `version = "*"` / `">= 0"`, lock file present and committed to git | FAIL / WARN |
| 6. Outputs | Every `output` block has a `description` | WARN |
| 7. Security | `sensitive = false`, literal defaults on secret-looking variables, secret-looking variables not marked sensitive, literal credential arguments | FAIL / WARN |
| 8. Drift | Only when the directory has state or a configured backend: full `tofu init`, then `plan -detailed-exitcode` | FAIL / WARN |

Exit codes: `0` when nothing failed (warnings are allowed), `1` when any check failed, `2` for a usage error.

> **Side effects:** the script runs `tofu init` in the target directory, so it creates or updates `.terraform/` and `.terraform.lock.hcl` there, exactly as running `tofu init` yourself would. It never runs `apply` and never edits your `.tf` files.

### Real output

Running it on its own example directory before the first `apply` (OpenTofu 1.13.12, colours off):

```text
══════════════════════════════════════════
  OpenTofu Healthcheck
[INFO]   Directory : /course/modules/13-healthcheck/examples
[INFO]   Date      : 2026-12-19 07:06:02
══════════════════════════════════════════

── 1. Binary
[PASS] tofu found: 1.13.12

── 2. Files
[PASS] configuration files found: 4 (.tf/.tofu)
[PASS] versions.tf present

── 3. Format (tofu fmt -check)
[PASS] fmt: all files are correctly formatted

── 4. Validate (tofu init -backend=false && tofu validate)
[PASS] validate: configuration is valid

── 5. Version Constraints
[PASS] language compatible_with found: opentofu = ">= 1.13.0"
[PASS] provider versions: no wildcard constraints found
[WARN] .terraform.lock.hcl was missing — init has just created it; review and commit it

── 6. Output Documentation
[PASS] outputs: all 2 output(s) have a description

── 7. Security Smells
[PASS] security: no 'sensitive = false' overrides found
[PASS] security: no hardcoded defaults on secret-looking variables
[PASS] security: secret-looking variables are marked sensitive
[PASS] security: no literal credential arguments found
[INFO]   For real projects add a scanner (Trivy, Checkov) and policy checks — see Module 15

── 8. Plan / Drift Detection
[INFO] plan: skipped (no state or backend found — run 'tofu init' and 'tofu apply' first)

══════════════════════════════════════════
  Results
  12 passed   1 warned   0 failed
══════════════════════════════════════════
```

After `tofu apply`, section 8 runs a plan:

```text
── 8. Plan / Drift Detection
[PASS] plan: no changes — infrastructure matches the configuration
```

Delete `/tmp/tofu-healthcheck-demo/healthcheck-report.json` by hand to simulate drift, and it reports:

```text
── 8. Plan / Drift Detection
[WARN] plan: changes pending — Plan: 1 to add, 0 to change, 0 to destroy.
```

A broken configuration (here Module 14's `01-typo-reference`) fails in section 4 and makes the script exit 1:

```text
── 4. Validate (tofu init -backend=false && tofu validate)
[FAIL] validate: errors found:
       Error: Unsupported attribute
         on main.tf line 18, in resource "local_file" "copy":
         18:   content = local_file.source.contnet
       This object has no argument, nested block, or exported attribute named
       "contnet". Did you mean "content"?
```

### How it is built

A few techniques in the script are worth reusing in your own tooling:

- **`set -euo pipefail` with captured exit codes.** A failing command inside `$(…)` would stop the script, so every command that may fail is written as `rc=0; out="$(cmd)" || rc=$?`.
- **Block-aware parsing with `awk`.** Grep sees one line at a time, but HCL attributes can be on any line of a block. Sections 6 and 7 track `{` and `}` to know which `output`/`variable` block a line belongs to, so `default = "…"` three lines below `variable "db_password" {` is still found.
- **POSIX character classes.** `[[:space:]]` instead of `\s`, which `grep -E` does not support everywhere.
- **Both file extensions.** OpenTofu reads `.tf` and `.tofu` files (a `.tofu` file overrides the `.tf` file with the same name), so the script checks both.
- **Plan only when it can work.** `init -backend=false` is enough for `validate`, but a plan needs the real backend. `.terraform/terraform.tfstate` is **not** state: it is the backend cache written by a previous full `tofu init`. The script uses it (or a local `terraform.tfstate`) as the signal that a full `init` and a plan make sense.
- **No colour when it isn't wanted.** `--no-color`, the `NO_COLOR` variable, or output that isn't a terminal (for example CI logs) all switch colours off.

[↑ Back to TOC](#table-of-contents)

---

## Security Smell Detection

| Anti-pattern | How `healthcheck.sh` detects it |
|---|---|
| `sensitive = false` on an output | grep for `sensitive[[:space:]]*=[[:space:]]*false` |
| Hardcoded secret as a variable default | awk: variable name matches `password`, `token`, `api_key`, `credential`… and its block has `default = "literal"` |
| Secret-looking variable not marked sensitive | awk: same variables without `sensitive = true` |
| Literal credentials as arguments, including in `backend` blocks | grep for `password = "…"`, `token = "…"`, `secret_key = "…"` that are not references |
| Unconstrained provider versions | grep for `version = "*"` or `">= 0"` |
| Missing OpenTofu version constraint | grep for `opentofu =` (the `language` block) or `required_version` in `.tofu` files; warns when only a `.tf` `required_version` exists |

These are **heuristics**: they find the obvious mistakes cheaply, they produce some false positives (a `token_ttl = "1h"` argument looks like a credential), and they miss anything subtler. They also only look at the configuration, not the plan. For real projects, add:

- **Misconfiguration scanners** such as [Trivy](https://trivy.dev/) and [Checkov](https://www.checkov.io/), which know hundreds of provider-specific rules (public buckets, open security groups, missing encryption).
- **Policy as code** with [Open Policy Agent](https://www.openpolicyagent.org/) and [Conftest](https://www.conftest.dev/), which evaluate your own rules against `tofu show -json` plan output.

Both are covered in [Module 15 — Security & Policy as Code](../15-security-and-policy/15-security-and-policy.md).

Remember that `sensitive = true` only hides values in CLI output. The values are still stored in plain text in state and saved plan files unless you enable state encryption ([Module 09](../09-backends-and-remote-state/09-backends-and-remote-state.md)).

[↑ Back to TOC](#table-of-contents)

---

## State Health

### Inventory

```bash
tofu state list                       # every managed object
tofu state show local_file.report     # one object in detail

# Raw state as JSON (contains sensitive values in clear text — handle with care)
tofu state pull | jq '.resources | length'
tofu state pull | jq '[.resources[].type] | group_by(.) | map({type: .[0], count: length})'
```

### Drift and orphans

- **Drift** (someone changed or deleted an object by hand) shows up in `tofu plan`. Use `tofu plan -refresh-only` to see only the differences between state and reality, without the effect of code changes.
- **Orphans**: if you delete a resource block from the code, the object stays in state and `tofu plan` proposes to destroy it. That is expected; apply it, or use a `removed` block if the object should be kept but no longer managed ([Module 12](../12-advanced-patterns/12-advanced-patterns.md)).

### Serial and lineage

```bash
tofu state pull | jq '{serial, lineage}'
```

`serial` goes up by one every time the state is written; `lineage` is a unique ID fixed when the state was first created. A different lineage means you are looking at a different state (wrong backend key or workspace). A serial that jumps a lot in a short time means many writes, which is worth investigating (a loop in automation, or many concurrent runs).

[↑ Back to TOC](#table-of-contents)

---

## Dependency and Version Hygiene

### Provider version constraints

Every provider needs a `source` and a `version` constraint, typically pessimistic (`~> 2.5` allows 2.5, 2.6 … but not 3.0). Avoid `*` and `>= 0`, which allow any future major version.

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
  }
}
```

### OpenTofu version constraint

This course targets OpenTofu 1.13, so every example declares `language { compatible_with { opentofu = ">= 1.13.0" } }`. Since OpenTofu 1.12, `required_version` in a `.tf` file is accepted but ignored; it is only enforced in `.tofu` files (see [Module 02](../02-installation/02-installation.md#declaring-the-opentofu-version) and [Module 16](../16-migrating-from-terraform/16-migrating-from-terraform.md) for keeping Terraform-compatible `versions.tf` and `versions.tofu` side by side). Teams that want to control upgrades tightly use `~> 1.13.0` (any 1.13.x patch release) and raise it deliberately.

### The lock file

`.terraform.lock.hcl` records the exact provider versions `init` selected and their checksums. **Commit it**, so that every teammate and every CI run uses the same, verified provider builds. The healthcheck warns when the file is missing, not tracked, or ignored by `.gitignore`.

```bash
git status .terraform.lock.hcl
git check-ignore -v .terraform.lock.hcl   # prints the rule if it is ignored
```

If your team uses several platforms, record checksums for all of them:

```bash
tofu providers lock -platform=linux_amd64 -platform=linux_arm64 -platform=darwin_arm64
```

### Upgrade providers safely

```bash
tofu init -upgrade            # select the newest versions the constraints allow
git diff .terraform.lock.hcl  # review exactly what changed
tofu plan                     # check the new versions don't change infrastructure unexpectedly
```

[↑ Back to TOC](#table-of-contents)

---

## Integrating into CI

A healthcheck job can run before the plan job (see [Module 10](../10-cicd-integration/10-cicd-integration.md) for the full pipeline):

```yaml
# GitHub Actions — a job inside a workflow's `jobs:` map
healthcheck:
  name: Healthcheck
  runs-on: ubuntu-latest
  permissions:
    contents: read
  steps:
    - uses: actions/checkout@v7
    - uses: opentofu/setup-opentofu@v2
      with:
        tofu_version: "1.13.12"
        tofu_wrapper: false
    - name: Run healthcheck
      run: modules/13-healthcheck/examples/healthcheck.sh --no-plan modules/05-state-management/examples
```

The script exits non-zero on any `[FAIL]`, which fails the job. Use `--no-plan` here and leave drift detection to the plan job, which has the backend credentials.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/).

### Exercise 1 — Easy: Run the healthcheck on another module

```bash
cd modules/13-healthcheck/examples
./healthcheck.sh ../../05-state-management/examples
```

Which checks pass and which warn? Real result: everything passes except one warning, for the lock file that `init` just created. All five outputs are documented, including `state_commands`, whose description is a heredoc (`description = <<-EOT`):

```text
── 6. Output Documentation
[PASS] outputs: all 5 output(s) have a description
```

Then run it on a Module 14 broken configuration (for example `../../14-troubleshooting/examples/broken/05-invalid-count`) and note which section fails and the exit code (`echo $?`).

### Exercise 2 — Medium: Introduce and detect a security smell

1. Copy the example to a scratch directory: `cp -r modules/13-healthcheck/examples /tmp/hc-ex2 && cd /tmp/hc-ex2`
2. Add this variable to `variables.tf`:

   ```hcl
   variable "db_password" {
     description = "Database password"
     type        = string

     default = "SuperSecret123"
   }
   ```

3. Run `./healthcheck.sh --no-plan .`. Section 7 should report a `[FAIL]` and a `[WARN]`, even though `default` is on a different line from the variable name.
4. Fix it: remove the literal default (use `default = null` or none) and add `sensitive = true`. Supply the value at run time with `TF_VAR_db_password`.
5. Re-run the healthcheck: section 7 should be all `[PASS]`.

### Exercise 3 — Hard: Custom healthcheck rule

Section 6 already checks that every output has a description. Add a similar rule for variables:

> **Rule:** every `variable` block must have a non-empty `description` **and** a `type`.

- Check every `.tf` and `.tofu` file in the target directory
- Report each offending variable as `file:line`
- Print `[PASS]` or `[FAIL]`, and make a failure count towards the exit code
- Hint: reuse the `awk` block tracking from section 6

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. What do exit codes 0, 1 and 2 of `tofu plan -detailed-exitcode` mean, and why does this matter in a script that uses `set -e`?

<details><summary>Answer</summary>

0 = no changes, 1 = error, 2 = changes pending. Under `set -e` a non-zero exit stops the script, so exit code 2 (which is not an error) would abort it. Capture the code with `rc=0; tofu plan -detailed-exitcode || rc=$?`.

</details>

2. Why can `tofu validate` run after `tofu init -backend=false`, while `tofu plan` cannot?

<details><summary>Answer</summary>

`validate` only needs the providers' schemas; it never reads state. `plan` must read the current state from the backend and refresh real objects, so it needs a full `init` with the backend configured (and its credentials).

</details>

3. What is `.terraform/terraform.tfstate`?

<details><summary>Answer</summary>

Not your infrastructure state. It is the backend cache that a full `tofu init` writes, recording which backend this working directory uses. Its presence tells you the directory has been initialised with a backend.

</details>

4. Why does a line-by-line `grep` miss many hardcoded secrets, and how does the script avoid this?

<details><summary>Answer</summary>

In HCL the variable name and its `default` are usually on different lines, so a single-line pattern that needs both never matches. The script parses whole `variable` blocks with `awk`, tracking braces, and checks the name and the `default` of the same block.

</details>

5. Should `.terraform.lock.hcl` be committed? Why?

<details><summary>Answer</summary>

Yes. It records the exact provider versions and checksums, so every teammate and CI run installs the same verified builds. Update it deliberately with `tofu init -upgrade` and review the diff.

</details>

6. Does `sensitive = true` keep a value out of the state file?

<details><summary>Answer</summary>

No. It only redacts the value in CLI output. The value is still in state and saved plans in plain text unless state encryption is enabled.

</details>

7. What does the healthcheck change in the directory it checks?

<details><summary>Answer</summary>

It runs `tofu init`, so it creates or updates `.terraform/` and `.terraform.lock.hcl`. It never applies changes or edits configuration files.

</details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu docs: `tofu validate`](https://opentofu.org/docs/cli/commands/validate/)
- [OpenTofu docs: `tofu fmt`](https://opentofu.org/docs/cli/commands/fmt/)
- [OpenTofu docs: `tofu plan` (including `-detailed-exitcode`)](https://opentofu.org/docs/cli/commands/plan/)
- [OpenTofu docs: Dependency lock file](https://opentofu.org/docs/language/files/dependency-lock/)
- [Trivy — IaC misconfiguration scanning](https://trivy.dev/)
- [Checkov — static analysis for IaC](https://www.checkov.io/)
- [Conftest — policy tests with Open Policy Agent](https://www.conftest.dev/)
- [ShellCheck — lint your own healthcheck scripts](https://www.shellcheck.net/)

[↑ Back to TOC](#table-of-contents)

---

## Summary

- A healthcheck is a non-destructive audit: format, validate, versions, outputs, security smells and drift.
- `validate` needs only `init -backend=false`; a drift `plan` needs the real backend and credentials.
- Under `set -e`, capture non-zero exit codes (`|| rc=$?`), especially `plan -detailed-exitcode`'s 2.
- Parse HCL blocks, not single lines, when looking for patterns that span several lines.
- Shell heuristics are a first line of defence; use scanners and policy as code for real projects (Module 15).
- Commit `.terraform.lock.hcl`, pin the OpenTofu version (`language { compatible_with }`) and provider versions, and upgrade deliberately.

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 14 — Troubleshooting →](../14-troubleshooting/14-troubleshooting.md)**

[↑ Back to TOC](#table-of-contents)


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
