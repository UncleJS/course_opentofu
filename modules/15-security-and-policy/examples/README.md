# Module 15 — Examples

[![Module](https://img.shields.io/badge/module-15%20of%2018-blue?style=flat-square)](../15-security-and-policy.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

[← Back to the lesson](../15-security-and-policy.md#overview)

| Directory / file | Lesson section | How to run |
|---|---|---|
| [`encryption/`](encryption/) | [State and Plan Encryption](../15-security-and-policy.md#state-and-plan-encryption-in-depth) | `TF_VAR_state_passphrase=course-demo-passphrase-NOT-A-SECRET tofu init && tofu apply` |
| [`encryption/encryption-walkthrough.sh`](encryption/encryption-walkthrough.sh) | [Walkthrough: migrate in, rotate, migrate out](../15-security-and-policy.md#walkthrough-migrate-in-rotate-migrate-out) | `./encryption-walkthrough.sh` (`-k` keeps the scratch directory) |
| [`external-key/`](external-key/) | [External key provider and `chain`](../15-security-and-policy.md#external-key-provider-and-chain) | `tofu init && tofu apply`, then `COURSE_KEY_ID=k2 tofu apply` |
| [`ephemeral/`](ephemeral/) | [Ephemeral Values and Write-Only Attributes](../15-security-and-policy.md#ephemeral-values-and-write-only-attributes) | `tofu init && tofu apply`, then `tofu state pull \| grep -c course-demo` |
| [`policy/`](policy/) | [Writing Rego policies](../15-security-and-policy.md#writing-rego-policies) | `conftest verify -p policy` |
| [`guarded/`](guarded/) + [`run-policy.sh`](run-policy.sh) | [Running the policies on a real plan](../15-security-and-policy.md#running-the-policies-on-a-real-plan) | `./run-policy.sh`, or `./run-policy.sh -- -var file_permission=0666` |
| [`supply-chain/`](supply-chain/) | [Walkthrough: an air-gapped install](../15-security-and-policy.md#walkthrough-an-air-gapped-install) | `./supply-chain/airgap-demo.sh` (needs internet for step 1) |

Every passphrase and token in these examples is a fake demo value. The scripts work on scratch copies and support `-h`/`--help`.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
