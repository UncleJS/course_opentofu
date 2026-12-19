# Module 09 — State Encryption Example

[![Module](https://img.shields.io/badge/module-09%20of%2018-blue?style=flat-square)](../../09-backends-and-remote-state.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

## Table of Contents

- [Run it](#run-it)
- [Step 2: enforce encryption](#step-2-enforce-encryption)
- [What goes wrong](#what-goes-wrong)
- [Going back to plain state](#going-back-to-plain-state)

`versions.tf` encrypts the state and plan files with a key derived from a passphrase (`pbkdf2` key provider, `aes_gcm` method). It is **step 1** of a migration: the `fallback` to `method "unencrypted" "migrate" {}` lets OpenTofu still read state that was written before encryption was turned on.

## Run it

```bash
export TF_VAR_passphrase='pick-a-passphrase-of-16+-chars'
tofu init
tofu apply
jq 'keys' terraform.tfstate
# ["encrypted_data","encryption_version","lineage","meta","serial"]
```

The state file is still JSON, but the resources and outputs are inside `encrypted_data`. `meta` holds the key provider's salt and settings (not the key).

`.course-check.tfvars` contains a **fake** passphrase that only the course's automated check uses (`tofu plan -var-file=.course-check.tfvars`). Never keep a real passphrase in a file in the repository. Supply it with `TF_VAR_passphrase` from a secret store.

[↑ Back to TOC](#table-of-contents)

## Step 2: enforce encryption

After one successful apply, every state write is encrypted. Remove the fallback and the `unencrypted` method from `versions.tf`, then set `enforced = true` in both the `state` and `plan` blocks:

```hcl
state {
  method   = method.aes_gcm.main
  enforced = true
}
```

`tofu plan` should now say `No changes.` If you keep the `unencrypted` fallback and also set `enforced = true`, OpenTofu refuses: `Error: Unencrypted method is forbidden ... Unable to use unencrypted method since the enforced flag is set.`

[↑ Back to TOC](#table-of-contents)

## What goes wrong

| Situation | Result |
|---|---|
| Passphrase shorter than 16 characters | `passphrase is too short (minimum 16 characters)` |
| Wrong passphrase | `decryption failed for all provided methods ... cipher: message authentication failed` |
| No passphrase in a non-interactive run | `Failed to request input from user for variable var.passphrase` |
| Encryption block removed while the state is encrypted | OpenTofu cannot read the state; decrypt first (below) |

**Lose the passphrase and the state is gone.** There is no recovery.

[↑ Back to TOC](#table-of-contents)

## Going back to plain state

Make `unencrypted` the primary method and the old encryption the fallback, then apply once:

```hcl
method "unencrypted" "plain" {}

state {
  method = method.unencrypted.plain
  fallback {
    method = method.aes_gcm.main
  }
}
```

Key rotation, environment-variable configuration (`TF_ENCRYPTION`), cloud KMS key providers and encrypted `terraform_remote_state` are in [Module 15 — Security and Policy](../../../15-security-and-policy/15-security-and-policy.md).

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
