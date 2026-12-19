# Module 03 Examples — Providers & Resources

[![Module](https://img.shields.io/badge/module-03%20of%2018-blue?style=flat-square)](../03-providers-and-resources.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

Runnable example for [Module 03](../03-providers-and-resources.md). Everything is written below `./output`.

| File | What it shows |
|---|---|
| `versions.tf` | `required_providers` (incl. the built-in `terraform` provider), a default, an aliased and a `for_each` provider configuration |
| `variables.tf` | Inputs, including a cross-variable validation for `marker_environments` |
| `main.tf` | `for_each` with `random_pet` + `local_file`, `templatefile()` with `%{ for }` directives |
| `meta.tf` | `count`, `lifecycle` (`create_before_destroy`, `replace_triggered_by`), the `provider` meta-argument, provider `for_each` |
| `terraform_data.tf` | `terraform_data` with `triggers_replace`, `input`/`output` and a `local-exec` provisioner |
| `random.tf` | `random_password` with `keepers`, `random_uuid`, `random_shuffle`, `local_sensitive_file` |
| `data.tf` | A data source read during apply; provider-defined functions |
| `outputs.tf` | Outputs, incl. a sensitive one |

## How to run

```bash
tofu init
tofu plan          # note "data.local_file.index_readback will be read during apply"
tofu apply
tofu plan          # No changes
tofu output
tofu output -raw app_password

# Bump the build: terraform_data.build, release_notes (replace_triggered_by)
# and random_password.app (keepers) are replaced
tofu plan -var build_version=v2

tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
