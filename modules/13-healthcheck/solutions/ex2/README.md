<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

# Module 13 — Solution to Exercise 2: Detect and fix a hardcoded secret

[![Module](https://img.shields.io/badge/module-13%20of%2018-blue?style=flat-square)](../../13-healthcheck.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

← [Back to Module 13 — Healthcheck](../../13-healthcheck.md#exercises)

The smelly variable from the exercise:

```hcl
variable "db_password" {
  description = "Database password"
  type        = string

  default = "SuperSecret123"
}
```

Real healthcheck output for it. The default sits on a different line from the name, and the check still finds it because it reads whole `variable` blocks:

```text
── 7. Security Smells
[PASS] security: no 'sensitive = false' overrides found
[FAIL] security: possible hardcoded secret in a variable default:
       main.tf:1: variable "db_password" has a literal default
[WARN] security: secret-looking variables without 'sensitive = true':
       main.tf:1: variable "db_password" is not marked sensitive
```

The fixed configuration in this directory removes the literal default (`default = null`), adds `sensitive = true`, and only writes the credentials file when a value is supplied at run time:

```bash
cd modules/13-healthcheck/solutions/ex2
../../examples/healthcheck.sh --no-plan .     # section 7 is all [PASS]
tofu init && tofu apply                       # writes only README.txt
TF_VAR_db_password='from-your-vault' tofu apply   # also writes db.conf (mode 0600)
tofu destroy
```

`sensitive = true` hides the value in CLI output only. It is still stored in plain text in the state file, so protect state with encryption and access control (Module 09, Module 15).


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
