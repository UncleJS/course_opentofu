# Module 04 — Exercise 3 Solution: Sensitive and Ephemeral Handling

[![Module](https://img.shields.io/badge/module-04%20of%2018-blue?style=flat-square)](../../04-variables-and-outputs.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 3](../../04-variables-and-outputs.md#exercise-3--hard-variable-schema-with-sensitive-and-ephemeral-handling).

- `var.services` (not sensitive) drives every `for_each`; `var.api_keys` (sensitive) is only looked up by key. Using `for_each = var.api_keys` fails with "Invalid for_each argument", because instance keys would reveal the sensitive value.
- A cross-variable validation checks that every service has a key.
- Only a SHA-256 hash of each key is written, with `local_sensitive_file` and mode `0600`.
- `deploy_token` is `ephemeral`: it is used in the provisioner's environment and never written to state.
- The comment at the top of `main.tf` answers step 7.

## How to run

```bash
tofu init
TF_VAR_deploy_token=s3cr3t tofu apply
tofu output                      # api_keys = <sensitive>
grep -c s3cr3t terraform.tfstate # 0: ephemeral values are not stored
grep -c example-api-key terraform.tfstate   # > 0: sensitive values ARE stored
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
