# Module 03 — Exercise 2 Solution: for_each with random_pet

[![Module](https://img.shields.io/badge/module-03%20of%2018-blue?style=flat-square)](../../03-providers-and-resources.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 2](../../03-providers-and-resources.md#exercise-2--medium-for_each-with-random_pet). One `random_pet` and one `local_file` per environment, keyed by name. Removing `staging` destroys only `local_file.config["staging"]` and `random_pet.name["staging"]` ("because key ["staging"] is not in for_each map"); with `count`, the `prod` instances would shift index and be replaced.

## How to run

```bash
tofu init
tofu apply
tofu plan -var 'environments={dev="Development — fast iteration",prod="Production — stable"}'
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
