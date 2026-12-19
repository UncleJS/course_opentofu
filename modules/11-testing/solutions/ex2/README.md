<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 11 — Exercise 2 Solution: Test a module from scratch

[![Module](https://img.shields.io/badge/module-11%20of%2018-blue?style=flat-square)](../../11-testing.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

[← Back to the lesson](../../11-testing.md#exercise-2--medium-test-a-module-from-scratch)

A small root module ([`main.tf`](main.tf)) calls module 06's [`file-generator`](../../../06-modules/examples/file-generator/) and exposes `file_paths` and `total_files_created`. It has two test files:

| File | Kind | What it covers |
|---|---|---|
| [`tests/file_generator_unit.tftest.hcl`](tests/file_generator_unit.tftest.hcl) | Unit, mocked | Targets the child module with `run { module { source } }` and `mock_provider "local"`: file count, `file_paths` keys, prefix rule, `expect_failures` for `var.files` and `var.file_permission` |
| [`tests/root_module.tftest.hcl`](tests/root_module.tftest.hcl) | Integration, real files | Plan with defaults, apply creates 2 files with the right names, `expect_failures` for the root's `var.environment` |

The module source in the unit tests, `../../../06-modules/examples/file-generator`, is resolved from this directory (the root module), not from `tests/`.

## Run it

```bash
cd modules/11-testing/solutions/ex2
tofu init
tofu test
```

Output (OpenTofu 1.13.12):

```text
tests/file_generator_unit.tftest.hcl... pass
  run "counts_and_names"... pass
  run "no_prefix_means_no_dash"... pass
  run "rejects_empty_files_map"... pass
  run "rejects_bad_permission"... pass
tests/root_module.tftest.hcl... pass
  run "plan_succeeds_with_defaults"... pass
  run "apply_creates_files"... pass
  run "rejects_unknown_environment"... pass

Success! 7 passed, 0 failed.
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
