# Module 17 Example — convert() and assume* Functions (1.13+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-113). `convert()` takes any type constraint. `assumelistlength()` lets `count` use a value whose length is only known after apply.

## How to run

```bash
tofu init
tofu plan       # per_zone[0] and per_zone[1] are planned
tofu apply
tofu destroy
echo 'assumeequal(2, 3)' | tofu console   # Error: the actual value does not match the assumed value
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
