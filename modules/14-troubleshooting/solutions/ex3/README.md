<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

# Module 14 — Solution to Exercise 3: Missing required variable

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../14-troubleshooting.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../14-troubleshooting.md#exercises) · [Broken version](../../examples/broken/03-missing-required/)

**Fix:** Gave `var.owner_team` a default (fix option A). Option B is `-var="owner_team=platform"`.

The full explanation, including the real error output, is in [`examples/broken/03-missing-required/README.md`](../../examples/broken/03-missing-required/README.md).

**Verify:**

```bash
cd modules/14-troubleshooting/solutions/ex3
tofu init -input=false
tofu validate
tofu plan -input=false
tofu apply -auto-approve -input=false
tofu destroy -auto-approve -input=false
```


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
