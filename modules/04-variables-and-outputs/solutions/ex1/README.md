# Module 04 — Exercise 1 Solution: Typed Variables and Outputs

[![Module](https://img.shields.io/badge/module-04%20of%2018-blue?style=flat-square)](../../04-variables-and-outputs.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 1](../../04-variables-and-outputs.md#exercise-1--easy-typed-variables-and-outputs): a `map(string)` of files created with `for_each`, a validated `file_permission`, and outputs built with `abspath()` (because `local_file` paths are relative to the working directory).

## How to run

```bash
tofu init
tofu apply
tofu output file_map
tofu plan -var file_permission=644   # fails validation: needs a leading 0
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
