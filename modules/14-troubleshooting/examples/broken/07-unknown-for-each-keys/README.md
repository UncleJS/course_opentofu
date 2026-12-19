<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: plan -->
<!-- expected-error: cannot be determined until apply -->

# Bug 07 — `for_each` Keys Unknown Until Apply

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20plan-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/07-unknown-for-each-keys
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu plan -input=false` (OpenTofu 1.13.12 output, trimmed — the plan for the two `random_pet` resources is printed first):

```text
Plan: 2 to add, 0 to change, 0 to destroy.
╷
│ Error: Invalid for_each argument
│ 
│   on main.tf line 17, in resource "local_file" "per_pet":
│   17:   for_each = toset(random_pet.name[*].id)
│     ├────────────────
│     │ random_pet.name is tuple with 2 elements
│ 
│ The "for_each" set includes values derived from resource attributes that
│ cannot be determined until apply, and so OpenTofu cannot determine the full
│ set of keys that will identify the instances of this resource.
│ 
│ When working with unknown values in for_each, it's better to use a map
│ value where the keys are defined statically in your configuration and where
│ only the values contain apply-time results.
│ 
│ Alternatively, you could use the planning option
│ -exclude=local_file.per_pet to first apply without this object, and then
│ apply normally to converge.
╵
```

**What's wrong:** every `for_each` key becomes part of a resource address (`local_file.per_pet["<key>"]`), so OpenTofu must know all keys at plan time. Here the keys are the `random_pet` names, which don't exist until apply.

**Fix (preferred):** use static keys and keep the apply-time values in the map values:

```hcl
resource "local_file" "per_pet" {
  for_each = { for i, p in random_pet.name : "pet-${i}" => p.id }

  filename = "/tmp/tofu-broken-07/${each.key}.txt"
  content  = "hello ${each.value}\n"
}
```

The keys `pet-0` and `pet-1` come from the static `count`, so they are known at plan time.

**Workaround:** `tofu apply -exclude=local_file.per_pet` (1.9+), then a normal `tofu apply`. This two-step apply hides the design problem and has to be repeated whenever the keys change, so prefer the static-key fix.

**Lesson:** keys must be known at plan time; values may be unknown. The same rule applies to `count`: `count = length(some_unknown_list)` fails with `Invalid count argument`.


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
