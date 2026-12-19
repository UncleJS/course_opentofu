# Module 05 — Exercise 3 Solution: Drift Remediation Runbook

[![Module](https://img.shields.io/badge/module-05%20of%2018-blue?style=flat-square)](../../05-state-management.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Example runbook for [Exercise 3](../../05-state-management.md#exercise-3--hard-drift-detection-and-remediation-runbook), using `../../examples`.

## What the drift looks like

After `rm output/dev/config-02.json` and `echo extra >> output/dev/manifest.json`, `tofu plan -refresh-only` reports **both** files as deleted:

```
  # local_file.config["config-02"] has been deleted
  # local_file.manifest has been deleted
```

`local_file` identifies a file by the hash of its expected content, so a changed file looks the same as a missing one. Most cloud resources show an in-place `~` change instead.

## Runbook

```mermaid
flowchart TD
    S[Scheduled job:<br/>tofu plan -detailed-exitcode] -->|exit 2| D[Run tofu plan -refresh-only<br/>and save the output]
    D --> W{Who changed it<br/>and why?}
    W -->|Unauthorised or accidental| R[Reconcile:<br/>tofu apply]
    W -->|Intended, should be permanent| H[Change the HCL to match,<br/>review, tofu apply]
    W -->|Owned by another system| I[Add lifecycle ignore_changes<br/>for those attributes]
    R --> V[tofu plan shows No changes]
    H --> V
    I --> V
    V --> L[Record the event:<br/>ticket with plan output,<br/>cause, action, approver]
```

1. **Identify:** `tofu plan -refresh-only -no-color > drift-$(date +%Y-%m-%d).txt`. Every `has been deleted` or `has changed` line is a drifted resource. `tofu plan -detailed-exitcode` returns `2` when anything differs.
2. **Decide:** find out who made the change (audit logs, change tickets). Do not "accept" drift you do not understand.
3. **Reconcile** (undo the change): `tofu apply`. For the example this recreates both files.
4. **Accept** (keep the change): `tofu apply -refresh-only` records reality in state. For this example the two files are then removed from state, and the next `tofu plan` proposes to create them again, because the HCL still declares them. Accepting is only complete once the HCL also matches reality.
5. **Verify:** `tofu plan` must show `No changes.`
6. **Record:** keep the saved plan output, the cause, the decision and who approved it in the ticket.
7. **Prevent:** restrict write access to managed objects, run the drift check on a schedule (Module 10), and use `lifecycle { ignore_changes = [...] }` for attributes that another system legitimately owns.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
