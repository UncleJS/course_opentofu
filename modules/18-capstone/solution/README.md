# Module 18 Capstone — Reference Solution

[![Module](https://img.shields.io/badge/module-18%20of%2018-blue?style=flat-square)](../18-capstone.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

The finished platform config fleet from the [Module 18 capstone](../18-capstone.md), with all eight milestones done. Compare it with your own work; there is more than one good answer.

| Path | Milestone | What it shows |
|---|---|---|
| `state.tf` | 1 | `backend "local"` with `path = "state/${var.environment}.tfstate"` (early evaluation) |
| `variables.tf` | 1–5 | `const` environment, `optional()` service attributes, validation, sensitive passphrase |
| `modules/service/` | 2–4 | Typed module: `random_id` with prod-only `prevent_destroy`, templated config with pre/postconditions, `terraform_data` deployment marker, a `check` |
| `main.tf`, `outputs.tf`, `templates/` | 3–4 | `for_each` over services, YAML inventory, debug dump with `lifecycle { enabled }`, fleet `check`, output precondition |
| `encryption.tf` | 5 | `pbkdf2` + `aes_gcm` for state and plans, `enforced = true` |
| `refactor.tf` | 6 | `moved` (module and resource rename) and `removed` with `destroy = false` |
| `tests/` | 7 | Mocked unit tests and a real integration run |
| `policy/`, `scripts/policy-check.sh` | 8 | Rego policies with tests; plan, show JSON, conftest |
| `.github/workflows/ci.yml` | 8 | fmt, validate, test, per-environment plan and policy |
| `.course-check.tfvars` | — | Input for the course checker, with a **fake** passphrase. Never put a real one in a file. |

## How to run

The passphrase must be at least 16 characters. Pick your own; losing it means losing the state.

```bash
cd modules/18-capstone/solution
export TF_VAR_state_passphrase='choose-your-own-long-passphrase'

tofu init -reconfigure -var-file=env/dev.tfvars
tofu plan -var-file=env/dev.tfvars
tofu apply -var-file=env/dev.tfvars

tofu test -var-file=env/dev.tfvars     # 12 tests: mocked unit tests + integration
conftest verify -p policy              # policy unit tests
scripts/policy-check.sh prod           # plan prod and run the policies on it
```

Switch environments with `tofu init -reconfigure -var-file=env/<env>.tfvars`. Files are written to `output/<environment>/`, state to `state/<environment>.tfstate`.

`tofu destroy` works in dev and staging. In prod it is refused on purpose: the service ids are protected by `prevent_destroy`.

The CI workflow only runs from a repository root. Copy this directory into a repository of its own and add the secret `STATE_PASSPHRASE` to try it.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
