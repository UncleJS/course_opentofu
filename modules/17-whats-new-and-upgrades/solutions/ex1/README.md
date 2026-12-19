# Module 17 — Exercise 1 Solution: Replace count with enabled

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 1](../../17-whats-new-and-upgrades.md#exercise-1--easy-replace-count-with-enabled). The resource uses `lifecycle { enabled = var.write_report }` instead of `count = var.write_report ? 1 : 0`. A `moved` block maps the old address `local_file.report[0]` to `local_file.report`, so state that already exists is renamed, not recreated. The output guards the reference with a conditional, because a disabled resource is `null`.

## How to run

```bash
# Start from the "before" version in the exercise (count = ...), then:
tofu init
tofu apply
# Replace main.tf with this solution's main.tf
tofu plan      # local_file.report[0] has moved to local_file.report
               # Plan: 0 to add, 0 to change, 0 to destroy.
tofu apply
tofu state list   # local_file.report
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
