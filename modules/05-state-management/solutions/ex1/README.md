# Module 05 — Exercise 1 Solution: Inspect the State File

[![Module](https://img.shields.io/badge/module-05%20of%2018-blue?style=flat-square)](../../05-state-management.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Answer key for [Exercise 1](../../05-state-management.md#exercise-1--easy-inspect-the-state-file). Run it in `../../examples`.

1. `tofu state list` shows six addresses: `local_file.config["config-01"]`, `["config-02"]`, `["config-03"]`, `local_file.manifest`, `random_id.project` and `terraform_data.checkpoint`. `tofu state list local_file.config` shows only the three `config` instances.
2. `tofu state show random_id.project`: the `id` is the base64url form of the random bytes (for example `_gmczetdj2E`); `b64_std`, `b64_url`, `dec` and `hex` are computed. For `local_file.config["config-01"]` the `id` is the SHA-1 of the content, and all `content_*` hashes are computed.
3. In `terraform.tfstate`:
   - `serial` is `1` right after the first apply.
   - `lineage` is a UUID such as `468d256f-5946-e790-b86c-a42e448b09e9`.
   - `local_file.manifest` has `"dependencies": ["random_id.project"]`.
4. A second `tofu apply` with no changes prints `No changes.` and does **not** write a new state, so the serial stays the same.
5. `tofu apply -var resource_count=4` creates `config-04` and changes the manifest, so a new state is written and the serial increases.

How to check the serial quickly:

```bash
jq .serial terraform.tfstate
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
