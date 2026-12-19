# Module 17 Example — Early Evaluation (1.8+)

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Part of [Module 17](../../17-whats-new-and-upgrades.md#opentofu-18). Variables drive the backend path, the module source and the state encryption passphrase. State is written encrypted to `state/<environment>.tfstate`.

## How to run

```bash
tofu init -var environment=prod
tofu apply -var environment=prod
head -c 200 state/prod.tfstate   # encrypted_data, not readable JSON

# The module source is resolved at init time: changing it needs a new init
tofu plan -var environment=prod -var module_variant=v1   # Error: Module source has changed
tofu init -var environment=prod -var module_variant=v1
tofu destroy -var environment=prod -var module_variant=v1
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
