# Module 17 Example — Ephemeral Variables (1.11+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-111). An ephemeral variable reaches a `local-exec` provisioner but is never stored in the state or a saved plan.

## How to run

```bash
tofu init
TF_VAR_api_token=from-env-123 tofu apply
grep -c from-env-123 terraform.tfstate    # 0
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
