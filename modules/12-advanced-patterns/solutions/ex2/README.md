<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 12 — Exercise 2 Solution: Refactor without destroying anything

[![Module](https://img.shields.io/badge/module-12%20of%2018-blue?style=flat-square)](../../12-advanced-patterns.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

[← Back to the lesson](../../12-advanced-patterns.md#exercise-2--medium-refactor-without-destroying-anything)

Compared with [`examples/`](../../examples/), this solution:

- renames `local_file.legacy_report` to `local_file.app_report` (same file name on disk, so nothing changes);
- replaces `null_resource.post_deploy` with `terraform_data.post_deploy` (`triggers` → `triggers_replace`);
- records both changes in [`refactor.tf`](refactor.tf) with two `moved` blocks;
- drops the `hashicorp/null` provider from [`versions.tf`](versions.tf).

## Walk-through

Start from state created by `examples/`:

```bash
cp -r modules/12-advanced-patterns/examples /tmp/m12 && cd /tmp/m12
tofu init && tofu apply -auto-approve
# ... null_resource.post_deploy (local-exec): [post-deploy] project=advanced-demo env=dev id=...

cp modules/12-advanced-patterns/solutions/ex2/{main.tf,refactor.tf,versions.tf} .
tofu plan
```

```text
  # local_file.legacy_report has moved to local_file.app_report
  # null_resource.post_deploy has moved to terraform_data.post_deploy
Plan: 0 to add, 0 to change, 0 to destroy.
```

```bash
tofu apply -auto-approve   # Apply complete! Resources: 0 added, 0 changed, 0 destroyed.
tofu state list            # ... local_file.app_report ... terraform_data.post_deploy
tofu init                  # hashicorp/null is no longer in .terraform.lock.hcl
tofu plan                  # No changes.
```

The provisioner does **not** run again, because nothing was replaced.

`tofu init` must still install `hashicorp/null` for the first plan, because the existing lock file and state reference it. After the moving apply, nothing in config or state needs it, and the next `tofu init` removes it from the lock file.

Keep `refactor.tf` until every state that could hold the old addresses (other workspaces, other environments, callers of a shared module) has been applied once.

↑ [Back to the lesson](../../12-advanced-patterns.md#exercises)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
