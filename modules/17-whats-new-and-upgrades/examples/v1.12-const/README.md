# Module 17 Example — const Variables (1.12+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-112). A `const = true` variable selects the module source. Set `const = false` in `main.tf` and run `tofu init` to see the error.

## How to run

```bash
tofu init
tofu apply
tofu init -var files_version=v1 && tofu apply -var files_version=v1
tofu destroy -var files_version=v1
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
