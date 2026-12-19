# Module 17 — Exercise 2 Solution: Deprecate a Module Input

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 2](../../17-whats-new-and-upgrades.md#exercise-2--medium-deprecate-a-module-input). The module in `modules/bucket-name` adds the new input `prefix`. It keeps `name_prefix` with a `deprecated` message and falls back to it with `coalesce(var.prefix, var.name_prefix, "app")`. The root module calls it both ways: the old caller gets a warning, and both produce `billing-dev`.

## How to run

```bash
tofu init
tofu plan      # Warning: Variable marked as deprecated by the module author (old_caller only)
tofu apply     # names = ["billing-dev", "billing-dev"]
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
