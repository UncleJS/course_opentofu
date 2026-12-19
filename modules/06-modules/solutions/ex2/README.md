# Module 06 — Exercise 2 solution

[![Module](https://img.shields.io/badge/module-06%20of%2018-blue?style=flat-square)](../../06-modules.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Calls the [Exercise 1 `file-set` module](../ex1/modules/file-set/) with `for_each`, once per environment, and flattens all outputs into one map with `merge([...]...)`.

```bash
tofu init
tofu apply
tofu state list | grep module.env
```

Step 4, removing one environment:

```bash
tofu apply -var 'environments={dev={subdir="dev",files={config="debug = true",notes="Developer sandbox"}},prod={subdir="prod",files={config="debug = false\nreplicas = 3"}}}'
```

The plan destroys only the two `module.env["staging"]` files (`Plan: 0 to add, 0 to change, 2 to destroy.`). `dev` and `prod` are untouched: with `for_each` the instance key is the map key, not a list position.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
