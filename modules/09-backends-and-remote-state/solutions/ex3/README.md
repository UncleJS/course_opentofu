# Module 09 — Exercise 3 Solution: Encrypt Existing State

[![Module](https://img.shields.io/badge/module-09%20of%2018-blue?style=flat-square)](../../09-backends-and-remote-state.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

`main.tf` and `versions.tf` are the **final** configuration: encryption enforced for state and plan. `.course-check.tfvars` holds a fake passphrase for the course's automated check only.

The passphrase is needed by **every** command, `tofu init` included:

```bash
export TF_VAR_passphrase='my-own-passphrase-123'
```

## Steps and real output (OpenTofu 1.13.12)

1. Start with `versions.tf` containing only `required_providers` (no `encryption` block):

   ```bash
   tofu init && tofu apply
   jq -r '.resources[0].instances[0].attributes.result' terraform.tfstate
   # 71KGf9...   <- the password, in clear text
   ```

2. Add the migration block from [examples/encryption/versions.tf](../../examples/encryption/versions.tf) (`method "unencrypted" "migrate" {}` plus `fallback`):

   ```bash
   tofu plan                  # No changes. (the state is still plain on disk)
   tofu apply                 # Apply complete! Resources: 0 added, 0 changed, 0 destroyed.
   jq -c keys terraform.tfstate
   # ["encrypted_data","encryption_version","lineage","meta","serial"]
   grep -c '"result"' terraform.tfstate     # 0
   ```

   Even an apply with no changes rewrites the state, now encrypted.

3. Replace `versions.tf` with this directory's version (`enforced = true`, no fallback):

   ```bash
   tofu plan                  # No changes. Your infrastructure matches the configuration.
   ```

4. Errors:

   ```bash
   TF_VAR_passphrase='wrong-passphrase-12345' tofu plan
   # Error: Error acquiring the state lock
   # Error message: failed to write backup file: decryption failed for all
   # provided methods
   # attempted decryption failed for state: decryption failed: cipher: message
   # authentication failed

   unset TF_VAR_passphrase
   tofu plan -input=false
   # Error: Failed to request input from user for variable var.passphrase
   ```

   Without `-input=false`, OpenTofu prompts for the passphrase.

5. Bonus, decrypting: use `method "unencrypted" "plain" {}` as the `state` method with `method.aes_gcm.main` as the `fallback`, then run `tofu apply -refresh-only`. The state file is plain JSON again (`"version": 4, "terraform_version": ...`).

The output `db_password_length` uses `nonsensitive(length(...))`: the result of `random_password` is sensitive, and so is anything derived from it, unless you un-mark it on purpose.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
