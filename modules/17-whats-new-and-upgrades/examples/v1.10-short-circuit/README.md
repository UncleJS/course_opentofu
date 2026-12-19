# Module 17 Example — Short-Circuit && / || and Negative element() (1.10+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-110). `var.tls != null && var.tls.enabled` works when `tls` is null, because 1.10 stops evaluating at the first decisive operand.

## How to run

```bash
tofu init
tofu apply                                        # tls_enabled = false, port = 80
tofu apply -var 'tls={enabled=true,port=8443}'    # tls_enabled = true, port = 8443
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
