# Module 17 Example — deprecated Variables and Outputs (1.10+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-110). The child module in `modules/app` deprecates one input and one output; the root module uses both and gets two warnings.

## How to run

```bash
tofu init
tofu plan    # Warning: Variable marked as deprecated by the module author
             # Warning: Value derived from a deprecated source
tofu apply
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
