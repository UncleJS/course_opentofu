# Module 17 Example — The enabled Meta-Argument (1.11+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-111). `lifecycle { enabled = var.write_notes }` replaces `count = var.write_notes ? 1 : 0`. The resource keeps a plain address (no `[0]`); a disabled resource is `null`.

## How to run

```bash
tofu init
tofu apply
tofu plan -var write_notes=false    # 1 to destroy
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
