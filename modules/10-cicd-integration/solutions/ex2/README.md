# Module 10 — Exercise 2 Solution: Plan/Apply Gate

[![Module](https://img.shields.io/badge/module-10%20of%2018-blue?style=flat-square)](../../10-cicd-integration.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

[← Back to the lesson](../../10-cicd-integration.md#exercise-2--medium-planapply-gate)

[`plan-gate.sh`](plan-gate.sh) runs the same plan → review → apply sequence as a pipeline:

1. `tofu plan -detailed-exitcode -out=tfplan`, capturing the exit code (`|| rc=$?`) so that exit code 2 doesn't abort the script under `set -e`.
2. `tofu show -no-color tfplan` — the review step.
3. `tofu apply tfplan` — only after approval, and only the saved plan.

```bash
cd modules/10-cicd-integration/examples
../solutions/ex2/plan-gate.sh              # asks "Apply these changes? (yes/no)"
APPROVE=yes ../solutions/ex2/plan-gate.sh  # unattended, like an approved CI job
../solutions/ex2/plan-gate.sh -C ../examples </dev/null   # no terminal, no APPROVE: refuses (exit 3)
```

Exit codes: `0` applied or nothing to do, `1` error, `3` not approved.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
