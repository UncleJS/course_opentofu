# Module 17 Example — destroy = false and Dynamic prevent_destroy (1.12+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-112). `local_file.audit_log` is forgotten, not deleted, on destroy. `prevent_destroy` takes a variable. There is no automated apply here, because `tofu destroy` deliberately exits 1.

## How to run

```bash
tofu init
tofu apply
tofu destroy                           # 1 to forget; exits 1 with "left behind forgotten instances"
ls output/                             # audit.log is still there
tofu apply -var protect_database=true
tofu destroy -var protect_database=true   # Error: Resource instance cannot be destroyed
tofu destroy -suppress-forget-errors   # exits 0
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
