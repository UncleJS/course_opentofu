<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: init -->
<!-- expected-error: Invalid combination of "count" and "for_each" -->

# Bug 05 — Invalid Combination of `count` and `for_each`

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20init-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/05-invalid-count
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu init` (OpenTofu 1.13.12 output):

```text
OpenTofu encountered problems during initialization, including problems
with the configuration, described below.

The OpenTofu configuration must be valid before initialization so that
OpenTofu can determine which modules and providers need to be installed.
╷
│ Error: Invalid combination of "count" and "for_each"
│ 
│   on main.tf line 13, in resource "local_file" "multi":
│   13:   count    = 2
│   14:   for_each = var.configs
│ 
│ The "count" and "for_each" meta-arguments are mutually-exclusive. Only one
│ may be used to be explicit about the number of resources to be created.
╵
```

**What's wrong:** `count` and `for_each` both decide how many instances exist, so a resource may use only one of them.

**Fix:** remove `count = 2` (line 13) and keep `for_each`:

```hcl
resource "local_file" "multi" {
  for_each = var.configs

  filename        = "/tmp/tofu-broken-05/${each.key}.txt"
  content         = each.value
  file_permission = "0644"
}
```

**Lesson:**

- Use `count` for N interchangeable instances, or `count = condition ? 1 : 0` for an optional resource.
- Use `for_each` when each instance needs a stable identity (a map or set key).
- To switch an existing resource from `count` to `for_each`, add `moved` blocks (`local_file.multi[0]` → `local_file.multi["a"]`) so nothing is destroyed — see [Module 05](../../../../05-state-management/05-state-management.md).


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
