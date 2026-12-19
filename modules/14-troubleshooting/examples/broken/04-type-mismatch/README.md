<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: init -->
<!-- expected-error: Invalid default value for variable -->

# Bug 04 — Type Mismatch

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20init-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/04-type-mismatch
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu init` (OpenTofu 1.13.12 output). `init` already parses the configuration, and a default value that doesn't match its type is a configuration error:

```text
OpenTofu encountered problems during initialization, including problems
with the configuration, described below.

The OpenTofu configuration must be valid before initialization so that
OpenTofu can determine which modules and providers need to be installed.
╷
│ Error: Invalid default value for variable
│ 
│   on main.tf line 10, in variable "replica_count":
│   10:   default = "three"
│ 
│ This default value is not compatible with the variable's type constraint: a
│ number is required.
╵
```

**What's wrong:** `replica_count` is declared as `number`, but its default `"three"` is a string that can't be converted to a number.

**Fix:** change line 10 to a numeric literal:

```hcl
default = 3
```

**Lesson:** OpenTofu converts types automatically where it can (`"3"` becomes `3`), but `"three"` can never be a number. Try conversions in `tofu console` (run it in a directory with a valid configuration, e.g. `solutions/ex4`):

```text
> tonumber("42")
42
> tonumber("three")
╷
│ Error: Invalid function argument
│ 
│   on <console-input> line 1:
│   (source code not available)
│ 
│ Invalid value for "v" parameter: cannot convert "three" to number; given
│ string must be a decimal representation of a number.
╵
```

If the same bad value comes from `-var` or a `.tfvars` file instead of the default, the error is different and appears at `plan`:

```text
│ Error: Invalid value for input variable
│ 
│   on main.tf line 6:
│    6: variable "replica_count" {
│ 
│ Unsuitable value for var.replica_count set using -var="replica_count=...":
│ a number is required.
```


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
