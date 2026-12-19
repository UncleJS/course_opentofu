# Module 10 — Exercise 3 Solution: Drift Check

[![Module](https://img.shields.io/badge/module-10%20of%2018-blue?style=flat-square)](../../10-cicd-integration.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

[← Back to the lesson](../../10-cicd-integration.md#exercise-3--hard-drift-detection)

[`drift-check.sh`](drift-check.sh) runs `tofu init`, then `tofu plan -refresh-only -detailed-exitcode` (or a full plan with `--full`), and turns the result into a CI-friendly exit code:

| Exit | Meaning |
|---|---|
| `0` | No drift |
| `1` | Error (init/plan failed, bad arguments, `tofu` missing) |
| `2` | Drift detected — report printed |

The report lists the drifted resources from the saved plan's JSON (`resource_drift`, needs `jq`), followed by the plan text and the two remediation choices.

## Try it

```bash
cd modules/10-cicd-integration/examples
tofu init -input=false && tofu apply -auto-approve -input=false
rm /tmp/tofu-cicd-demo/dev/svc-01.json
../solutions/ex3/drift-check.sh; echo "exit: $?"
```

Real output (trimmed):

```text
==================================================================
 DRIFT DETECTED (refresh-only plan) in /course/modules/10-cicd-integration/examples
 2026-12-19 06:50:48 UTC
==================================================================

Changed outside OpenTofu (state vs. reality):
  delete	local_file.deployment["svc-01"]

------------------------------ plan ------------------------------
...
  # local_file.deployment["svc-01"] has been deleted
...
------------------------------------------------------------------
Remediate: 'tofu apply' to revert the drift, or
           'tofu apply -refresh-only' to accept it into state.
exit: 2
```

After `tofu apply -auto-approve` the file is back and the script prints `OK: no drift detected (refresh-only plan) in …` and exits 0.

With `--full` the script also lists the planned actions (here `create local_file.deployment["svc-01"]`) and exits 2 for configuration changes that were never applied.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
