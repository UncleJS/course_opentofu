# Module 08 — Exercise 2 solution

[![Module](https://img.shields.io/badge/module-08%20of%2018-blue?style=flat-square)](../../08-functions-and-expressions.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Generates `output/inventory.ini` and `output/summary.txt` with `templatefile()`, and `output/compose.yaml` with `yamlencode()`, from one `services` variable.

```bash
tofu init
tofu apply
cat output/inventory.ini output/summary.txt output/compose.yaml
```

Points to notice:

- The templates only see the variables passed to `templatefile()`, so the grouping (`local.by_environment`) is computed in HCL and passed in.
- `compose.yaml` has no top-level `version:` key: it is obsolete in the Compose specification.
- `~` in `%{ for ... ~}` stops each directive from leaving an empty line.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
