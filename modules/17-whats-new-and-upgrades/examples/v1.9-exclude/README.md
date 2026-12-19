# Module 17 Example — -exclude, -exclude-file and -target-file

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-19). A `network → database → app` chain. Excluding `database` also skips `app`, which depends on it.

## How to run

```bash
tofu init
tofu plan -exclude=terraform_data.database    # 1.9+: only network
tofu plan -exclude-file=excludes.txt          # 1.10+: same, from a file
tofu plan -target-file=targets.txt            # 1.10+: only network
tofu apply
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
