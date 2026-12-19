<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: plan -->
<!-- expected-error: No value for required variable -->

# Bug 03 — Missing Required Variable

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20plan-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/03-missing-required
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu plan -input=false` (OpenTofu 1.13.12 output). `init` and `validate` pass, because variable values are only needed when planning:

```text
╷
│ Error: No value for required variable
│ 
│   on main.tf line 14:
│   14: variable "owner_team" {
│ 
│ The root module input variable "owner_team" is not set, and has no default
│ value. Use a -var or -var-file command line argument to provide a value for
│ this variable.
╵
```

Without `-input=false`, an interactive `tofu plan` would instead **prompt** for `var.owner_team` — and a CI job would hang waiting for input. That is why automation always sets `-input=false` or `TF_INPUT=false`.

**What's wrong:** `var.owner_team` has no `default`, so it is required, and nothing supplies it (no `-var`, `-var-file`, `*.auto.tfvars` or `TF_VAR_owner_team`).

**Fix option A** — add a default:

```hcl
variable "owner_team" {
  description = "Team responsible for this project."
  type        = string
  default     = "platform"
}
```

**Fix option B** — pass it at run time:

```bash
tofu plan -input=false -var="owner_team=platform"
# or
export TF_VAR_owner_team="platform"
tofu plan -input=false
```

**Lesson:** a variable without a `default` is a required input. Give it a sensible default when one exists; otherwise document it and supply it from a `.tfvars` file or the environment.


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
