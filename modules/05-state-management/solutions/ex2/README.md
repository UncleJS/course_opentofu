# Module 05 — Exercise 2 Solution: Rename Without Destroying

[![Module](https://img.shields.io/badge/module-05%20of%2018-blue?style=flat-square)](../../05-state-management.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Solution for [Exercise 2](../../05-state-management.md#exercise-2--medium-rename-without-destroying). This directory is `../../examples` after two refactorings, both written as `moved` blocks at the top of `main.tf`:

- `local_file.manifest` → `local_file.summary`
- `random_id.project` → `random_id.project["main"]` (the resource now uses `for_each`)

## How to run

```bash
# 1. Create the "old" infrastructure
cd ../../examples
tofu init && tofu apply -auto-approve

# 2. Use its state with the refactored code
cd ../solutions/ex2
cp ../../examples/terraform.tfstate .
cp -r ../../examples/output .
tofu init
tofu plan
```

The plan shows only moves, for example:

```
  # local_file.manifest has moved to local_file.summary
  # random_id.project has moved to random_id.project["main"]
```

Nothing is created or destroyed, because the objects keep their identity. Clean up with `tofu destroy` here and delete `../../examples/terraform.tfstate*`.

## State mv or moved?

- `tofu state mv` changes the state immediately, only in the state you are pointing at, and leaves no record in the code. Use it for one-off repairs, or in a configuration you alone manage.
- A `moved` block is code: it is reviewed, shown in the plan, and applied to **every** state that uses the configuration (each workspace, each caller of a shared module). Use it for all planned refactoring.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
