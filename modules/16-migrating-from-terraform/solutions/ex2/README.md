# Module 16 — Exercise 2 Solution: Retire `null_resource` with `moved`

[![Module](https://img.shields.io/badge/module-16%20of%2018-blue?style=flat-square)](../../16-migrating-from-terraform.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 2](../../16-migrating-from-terraform.md#exercise-2--medium-retire-null_resource-with-moved). The project after the cutover: `null_resource.release` becomes the built-in `terraform_data.release` through a cross-type `moved` block (OpenTofu 1.10+), `hashicorp/null` is dropped, and the OpenTofu constraint moves into a `language` block because the repository is now OpenTofu-only.

## How to run

Against the migrated lab state from Exercise 1 (no changes, one move):

```bash
cp main.tf outputs.tf versions.tf "$LAB"/
cd "$LAB"
tofu init
tofu plan        # null_resource.release has moved to terraform_data.release; 0 to add/change/destroy
tofu apply
grep '^provider' .terraform.lock.hcl    # only hashicorp/random is left
```

Or on its own, from an empty state:

```bash
tofu init
tofu apply
tofu plan        # No changes
tofu destroy
```

The `moved` block can stay in place for as long as anyone may still apply an old state; with an empty state it is simply ignored.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
