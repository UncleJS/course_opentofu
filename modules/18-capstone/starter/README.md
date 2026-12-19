# Module 18 Capstone — Starter

[![Module](https://img.shields.io/badge/module-18%20of%2018-blue?style=flat-square)](../18-capstone.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

The starting point for the [Module 18 capstone](../18-capstone.md): a small, deliberately naive configuration for a fleet of service config files. It plans and applies as it is. Every `TODO` names the milestone that replaces it.

| File | What it is now | Changed in |
|---|---|---|
| `versions.tf` | `language` block and `required_providers` | — |
| `variables.tf` | `environment`, `release`, `labels`, `services` (only `port` typed) | Milestones 1–5 |
| `main.tf` | `module "svc"`, a plain-text `local_file.inventory`, a legacy `hosts` file | Milestones 1–4 and 6 |
| `outputs.tf` | `environment`, `config_paths` | Milestone 3 |
| `templates/inventory.yaml.tftpl` | A stub | Milestone 3 |
| `modules/service/` | Writes a one-line `service.conf` | Milestones 2–4 |
| `env/*.tfvars` | Final values for dev, staging and prod | — |

Keep the addresses `module.svc`, `local_file.inventory` and `local_file.legacy_hosts` until Milestone 6: the refactor milestone renames and retires them without destroying anything.

## How to run

```bash
cp -r modules/18-capstone/starter ~/capstone
cd ~/capstone
tofu init
for e in dev staging prod; do
  tofu apply -var-file=env/$e.tfvars
done
```

Files are written to `output/<environment>/`. No local `tofu`? Use the course checker image with rootless Podman, as described in [Getting Started](../18-capstone.md#getting-started).

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
