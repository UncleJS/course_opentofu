# Module 15 — Solutions

[![Module](https://img.shields.io/badge/module-15%20of%2018-blue?style=flat-square)](../15-security-and-policy.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

[← Back to the lesson](../15-security-and-policy.md#exercises)

| Exercise | Solution | How to run | What it shows |
|---|---|---|---|
| Exercise 1 — Encrypt an existing state with `TF_ENCRYPTION` | [`ex1/migrate.sh`](ex1/migrate.sh) with [`ex1/main.tf`](ex1/main.tf) | `./migrate.sh` | Plaintext state, migration with an `unencrypted` fallback, the enforced steady state, and `tofu plan` failing without the key. Works on a scratch copy. |
| Exercise 2 — Your own policies, with tests | [`ex2/policy/ex2.rego`](ex2/policy/ex2.rego), [`ex2/policy/ex2_test.rego`](ex2/policy/ex2_test.rego), [`ex2/main.tf`](ex2/main.tf) | `conftest verify -p ex2/policy`, then `../examples/run-policy.sh -C ex2 -p ex2/policy -- -var password_length=8` | `deny` on short passwords and key material in `local_file`, `warn` on replacements, with unit tests |
| Exercise 3 — A hardened pipeline | [`ex3/secure-pipeline.sh`](ex3/secure-pipeline.sh) | `PIPELINE_PASSPHRASE=course-demo-pipeline-NOT-A-SECRET ./ex3/secure-pipeline.sh` | Mirror + lock, offline init, `TF_ENCRYPTION` for state and plan, policy gate (exit 3), apply of the saved plan, plaintext checks |

All scripts support `-h`/`--help`, need `tofu` (1.13+) and `jq`, and the policy steps need `conftest`. The course checker image has all of them.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
