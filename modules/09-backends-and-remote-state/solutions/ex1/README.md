# Module 09 — Exercise 1 Solution: Move State to a New Location

[![Module](https://img.shields.io/badge/module-09%20of%2018-blue?style=flat-square)](../../09-backends-and-remote-state.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

`main.tf` and `versions.tf` are the configuration **after** the migration. To repeat the exercise, start with the `backend "local"` block removed from `versions.tf`.

## Steps and real output (OpenTofu 1.13.12)

```bash
# 1. Without a backend block
tofu init
tofu apply              # Apply complete! Resources: 1 added, 0 changed, 0 destroyed.
ls                      # main.tf  output  terraform.tfstate  versions.tf

# 3. Add the backend block from versions.tf, then:
tofu plan
# Error: Backend initialization required, please run "tofu init"
# Reason: Initial configuration of the requested backend "local"

# 4. Migrate
tofu init -migrate-state          # answer "yes"
# (in a script: tofu init -migrate-state -force-copy; without -force-copy and
#  with -input=false it fails: "Can't ask approval for state migration when
#  interactive input is disabled.")

# 5. Check
tofu plan               # No changes. Your infrastructure matches the configuration.
ls . state
# .:     main.tf  output  state  terraform.tfstate  terraform.tfstate.backup  versions.tf
# state: inventory.tfstate
```

The old `terraform.tfstate` is still there: the local backend copies and does not delete. Remove it (and the `.backup`) once you have checked the new location.

**Bonus:** `tofu init -reconfigure` would have switched to `state/inventory.tfstate` without copying anything. Because the new file doesn't exist, the next `tofu plan` would have planned to create `local_file.inventory` again.

## Clean up

```bash
tofu destroy
rm -f terraform.tfstate terraform.tfstate.backup
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
