# Module 03 — Exercise 3 Solution: terraform_data Trigger Chain

[![Module](https://img.shields.io/badge/module-03%20of%2018-blue?style=flat-square)](../../03-providers-and-resources.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 3](../../03-providers-and-resources.md#exercise-3--hard-terraform_data-trigger-chain). The processor is replaced (and its provisioner re-runs) only when the config content changes; the notifier follows through `replace_triggered_by`. Verified: the second apply reports `No changes`, and `-var config_value=v2` re-runs exactly the two provisioners (`3 added, 0 changed, 3 destroyed`, including the rewritten config file). The `timestamp()` question is answered in a comment at the end of `main.tf`.

## How to run

```bash
tofu init
tofu apply                       # both provisioners run
tofu apply                       # No changes
tofu apply -var config_value=v2  # processor and notifier run again
cat output/process.log output/notified.txt
tofu destroy
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
