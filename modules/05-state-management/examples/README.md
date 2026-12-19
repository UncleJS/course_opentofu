# Module 05 Examples — State Management

[![Module](https://img.shields.io/badge/module-05%20of%2018-blue?style=flat-square)](../05-state-management.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

Runnable examples for [Module 05](../05-state-management.md). They use only the `local` and `random` providers and write files below `./output`.

| Directory | What it shows |
|---|---|
| `.` | State contents, `state list/show/mv/rm`, `-target`/`-exclude`, `-replace`, real drift with `plan -refresh-only` |
| `refactoring/before` | Starting point for the refactoring lab |
| `refactoring/after` | The same infrastructure after `moved`, `removed` and `import` blocks |

## Main example

```bash
tofu init
tofu apply
tofu state list
tofu state show random_id.project
tofu plan -target='local_file.config["config-01"]'
tofu plan -exclude=terraform_data.checkpoint
tofu apply -replace=terraform_data.checkpoint

# Real drift: change a file behind OpenTofu's back
echo tampered > output/dev/manifest.json
tofu plan -refresh-only

tofu destroy
```

## Refactoring lab

```bash
cd refactoring/before
tofu init && tofu apply -auto-approve

cd ../after
cp ../before/terraform.tfstate .
cp -r ../before/output .
tofu init
tofu plan     # 1 to import, 0 to add, 0 to change, 0 to destroy, 1 to forget
tofu apply
tofu destroy  # output/handover.txt stays: it is no longer managed
```

The lesson section [The Refactoring Lab](../05-state-management.md#the-refactoring-lab) explains the output.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
