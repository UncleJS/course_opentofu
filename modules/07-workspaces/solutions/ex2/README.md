# Module 07 — Exercise 2 solution

[![Module](https://img.shields.io/badge/module-07%20of%2018-blue?style=flat-square)](../../07-workspaces.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

One configuration whose file count depends on the workspace (dev 1, staging 2, prod 3). In `prod`, `prevent_destroy` is on, unless the break-glass variable `allow_prod_destroy` is set.

`prevent_destroy = local.is_prod && !var.allow_prod_destroy` needs **OpenTofu 1.12 or later**. Earlier versions (and Terraform) only accept a literal `true`/`false` there.

```bash
tofu init
for w in dev staging prod; do
  tofu workspace select -or-create "$w"
  tofu apply
done

tofu destroy                             # in prod: Error: Resource instance cannot be destroyed
tofu destroy -var allow_prod_destroy=true
```

Then destroy `dev` and `staging` from their workspaces.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
