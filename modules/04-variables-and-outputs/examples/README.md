# Module 04 Examples — Variables and Outputs

[![Module](https://img.shields.io/badge/module-04%20of%2018-blue?style=flat-square)](../04-variables-and-outputs.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

Runnable example for [Module 04](../04-variables-and-outputs.md). It writes files below `./output`.

| File | What it shows |
|---|---|
| `variables.tf` | Object type with `optional()` defaults, validations with interpolated messages, cross-variable validation (`max_replicas`), `sensitive`, `ephemeral` and `deprecated` variables |
| `terraform.tfvars` | Auto-loaded values (dev) |
| `prod.tfvars` | Values loaded only with `-var-file=prod.tfvars` |
| `main.tf` | Locals, `local_file`, `random_password` + `local_sensitive_file`, an ephemeral token used in a provisioner |
| `outputs.tf` | Outputs with a plan-safe `precondition`, and a `sensitive` output |

## How to run

```bash
tofu init
tofu plan
tofu apply
tofu output
tofu output -raw db_password

# Precedence: prod.tfvars beats terraform.tfvars
tofu plan -var-file=prod.tfvars

# Validation errors with the offending value in the message
tofu plan -var 'app={name="my-app",environment="test"}'
tofu plan -var max_replicas=0

# Deprecation warning
tofu plan -var log_format=json

# Ephemeral: the token is used, but never stored
TF_VAR_deploy_token=abc123 tofu apply -replace=terraform_data.deploy_hook
grep -c abc123 terraform.tfstate   # prints 0

tofu destroy
```

> The repository's `.gitignore` ignores `*.tfvars` files by default. The two `.tfvars` files here are course material, not secrets.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
