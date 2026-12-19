<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

# Demo — "Saved plan is stale"

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../../14-troubleshooting.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../../14-troubleshooting.md#saved-plan-is-stale)

The configuration in this directory is valid. The error comes from the **order of operations**, so a script reproduces it:

```bash
cd modules/14-troubleshooting/examples/stale-plan
./demo.sh
```

`demo.sh` saves a plan, lets a second `apply` change the state, applies the old plan file, recovers by planning again, and finally destroys everything. Real output (OpenTofu 1.13.12):

```text
==> 1. Save a plan (pet_count=1)
==> 2. Someone else applies first (pet_count=2) — the state serial moves on
==> 3. Apply the old saved plan
╷
│ Error: Saved plan is stale
│ 
│ The given plan file can no longer be applied because the state was changed
│ by another operation after the plan was created.
╵
tofu apply exited with 1
==> 4. Recover: plan again from the current state, then apply that plan
Applied the fresh plan.
==> Clean up
```

**Why:** a saved plan records the state **lineage and serial** it was computed from. If any other operation changes the state in between — another pipeline, a teammate's apply, a `state mv` — the plan no longer describes the real starting point, and OpenTofu refuses to apply it.

**Fix:** never "force" an old plan. Run `tofu plan -out=…` again, review it, and apply the new file. In CI, run plan and apply in the same pipeline, keep the time between them short, and serialise runs per state (for example with a `concurrency` group in GitHub Actions — see [Module 10](../../../10-cicd-integration/10-cicd-integration.md)).


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
