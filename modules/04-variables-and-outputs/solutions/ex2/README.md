# Module 04 — Exercise 2 Solution: Complex Object Variable with Validation

[![Module](https://img.shields.io/badge/module-04%20of%2018-blue?style=flat-square)](../../04-variables-and-outputs.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 2](../../04-variables-and-outputs.md#exercise-2--medium-complex-object-variable-with-validation). The `app` object uses `optional()` defaults and four validations whose messages include the bad value; `templatefile()` renders `output/app-config.json`.

## How to run

```bash
tofu init
tofu apply                      # uses dev.auto.tfvars
tofu output app_summary
tofu plan -var 'app={name="shop-api",environment="test"}'   # validation error
cp prod.tfvars.example prod.tfvars
tofu plan -var-file=prod.tfvars # -var-file beats *.auto.tfvars
tofu destroy
```

Precedence check: with `TF_VAR_app` exported, `dev.auto.tfvars` still wins, and `-var-file=prod.tfvars` wins over both. Environment variables have the lowest priority after defaults.

`.course-check.tfvars` is used by the course's automated checks.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
