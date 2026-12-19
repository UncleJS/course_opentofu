# Module 03 — Exercise 1 Solution: Create Local Files

[![Module](https://img.shields.io/badge/module-03%20of%2018-blue?style=flat-square)](../../03-providers-and-resources.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 1](../../03-providers-and-resources.md#exercise-1--easy-create-local-files). Two `local_file` resources with explicit permissions, and an output that uses `abspath()`. The version string comes from a variable: `timestamp()` would change on every run, so the file would be rewritten on every apply and `tofu plan` would never be clean.

## How to run

```bash
tofu init
tofu apply
tofu plan      # No changes
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
