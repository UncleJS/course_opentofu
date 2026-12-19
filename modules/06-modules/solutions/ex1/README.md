# Module 06 — Exercise 1 solution

[![Module](https://img.shields.io/badge/module-06%20of%2018-blue?style=flat-square)](../../06-modules.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

A reusable child module, [`modules/file-set`](modules/file-set/), with the usual layout: `main.tf`, `variables.tf`, `outputs.tf` and `versions.tf`. The root [`main.tf`](main.tf) calls it once.

```bash
tofu init
tofu apply
tofu state list   # module.app.local_file.this["config"], module.app.local_file.this["readme"]
```

Notes:

- The child module declares `required_providers` but has **no** `provider` block: it inherits the caller's configuration.
- `file_paths` uses `abspath()`, so the output is an absolute path whatever directory you run from.
- Exercises 2 and 3 reuse this module through a relative path (`../ex1/modules/file-set`).

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
