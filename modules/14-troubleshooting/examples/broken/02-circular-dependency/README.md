<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->
<!-- expected-stage: validate -->
<!-- expected-error: Error: Cycle: -->

# Bug 02 — Circular Dependency

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../../14-troubleshooting.md)
[![Fails at](https://img.shields.io/badge/fails%20at-tofu%20validate-red?style=flat-square)](../../../14-troubleshooting.md#broken-config-catalogue)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../../14-troubleshooting.md#broken-config-catalogue)

**Reproduce:**

```bash
cd modules/14-troubleshooting/examples/broken/02-circular-dependency
tofu init -input=false && tofu validate && tofu plan -input=false
```

**Fails at:** `tofu validate` (OpenTofu 1.13.12 output; the order of the two names can vary between runs):

```text
╷
│ Error: Cycle: terraform_data.b, terraform_data.a
│ 
│ 
╵
```

**What's wrong:** `terraform_data.a` declares `depends_on = [terraform_data.b]` **and** `terraform_data.b` declares `depends_on = [terraform_data.a]`. Each must finish before the other starts, so the dependency graph has a cycle and no valid order exists.

**Fix:** delete `depends_on = [terraform_data.b]` from `terraform_data.a` (line 21). Both resources already depend on `local_file.shared` through `triggers_replace`, an implicit reference.

**Lesson:** add `depends_on` only for ordering that OpenTofu cannot see from references. A cycle error lists every node in the loop. With longer cycles, run `tofu graph` (needs a valid configuration) on a copy with the suspect edge removed, or remove `depends_on` entries one at a time until `validate` passes.


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
