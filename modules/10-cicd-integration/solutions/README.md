# Module 10 — Solutions

[![Module](https://img.shields.io/badge/module-10%20of%2018-blue?style=flat-square)](../10-cicd-integration.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

[← Back to the lesson](../10-cicd-integration.md#exercises)

| Exercise | Solution | What it shows |
|---|---|---|
| Exercise 2 — Plan/apply gate | [`ex2/plan-gate.sh`](ex2/plan-gate.sh) | Saved plan, `-detailed-exitcode` under `set -e`, review, apply of that exact plan |
| Exercise 3 — Drift detection | [`ex3/drift-check.sh`](ex3/drift-check.sh) | Refresh-only (or `--full`) drift check with a per-resource report and CI exit codes |

Both scripts operate on [`../examples`](../examples/) (or any root module via `-C DIR`) and support `-h`/`--help`. Exercise 1 needs no solution beyond the commands in the lesson.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
