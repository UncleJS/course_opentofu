# Module 17 — Exercise 3 Solution: An Upgrade Pre-Flight Script

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 3](../../17-whats-new-and-upgrades.md#exercise-3--hard-an-upgrade-pre-flight-script). `upgrade-check.sh` runs the mechanical part of the upgrade runbook against one configuration directory:

1. prints `tofu version`;
2. saves `tofu state pull` to `<backup-dir>/state-<yyyy-MM-dd_HHmmss>.tfstate` (UTC; skipped when the state is empty);
3. copies `.terraform.lock.hcl`, runs `tofu init -upgrade` and prints a diff of the lock file;
4. runs `tofu plan -detailed-exitcode` and exits 1 unless the plan is a no-op.

The backup directory defaults to `<config-dir>/upgrade-backup`; a relative `[backup-dir]` is resolved against the directory you run the script from, not against `<config-dir>`. Keep it out of Git: the state copy can hold sensitive values.

## How to run

```bash
./upgrade-check.sh --help
./upgrade-check.sh ../../examples/v1.10-short-circuit      # FAIL until you have applied once
(cd ../../examples/v1.10-short-circuit && tofu apply -auto-approve)
./upgrade-check.sh ../../examples/v1.10-short-circuit      # OK: no changes
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
