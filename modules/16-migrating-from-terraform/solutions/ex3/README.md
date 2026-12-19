# Module 16 — Exercise 3 Solution: The Point of No Return

[![Module](https://img.shields.io/badge/module-16%20of%2018-blue?style=flat-square)](../../16-migrating-from-terraform.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 3](../../16-migrating-from-terraform.md#exercise-3--hard-the-point-of-no-return). Exercise 2's configuration plus [`encryption.tofu`](encryption.tofu): PBKDF2 + AES-GCM state encryption with an `unencrypted` fallback so the existing plaintext state can be read once. The block lives in a `.tofu` file, so Terraform would never even parse it.

## How to run

Against the lab state from Exercise 2:

```bash
cp encryption.tofu "$LAB"/
cd "$LAB"
export TF_VAR_state_passphrase='correct-horse-battery-staple'   # 16+ characters
tofu apply                       # "Warning: Unencrypted method configured", 0 changes
head -c 120 terraform.tfstate    # {"serial":...,"meta":{"key_provider.pbkdf2.lab":...},"encrypted_data":...
```

Then remove the `unencrypted` method and the `fallback` block, add `enforced = true` to `state`, and apply again.

## What breaks, and how to undo it

| Who reads the state | Result (real output, abbreviated) |
|---|---|
| Terraform 1.5.7 | `Unsupported state file format: The state file does not have a "version" attribute` |
| OpenTofu without the encryption config | `This state file is encrypted and can not be read without an encryption configuration` |
| OpenTofu with the wrong passphrase | `decryption failed for all provided methods ... cipher: message authentication failed` |

Only OpenTofu can undo it. Swap the roles in `state` (`method = method.unencrypted.migrate`, `fallback { method = method.aes_gcm.lab }`) and apply once: the state is written as plaintext again. After that, the rollback steps from Exercise 1 apply. Lose the passphrase and the state is gone for good, so back it up before you start.

The course checker only validates this directory (`.course-check-noplan`): `tofu init` evaluates the encryption block and needs `state_passphrase` before any `-var-file` is applied. `.course-check.tfvars` holds a clearly fake value for local runs: `tofu init -var-file=.course-check.tfvars && tofu plan -var-file=.course-check.tfvars`.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
