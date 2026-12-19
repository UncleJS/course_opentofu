<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 11 — Exercise 3 Solution: CI-style test runner

[![Module](https://img.shields.io/badge/module-11%20of%2018-blue?style=flat-square)](../../11-testing.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

[← Back to the lesson](../../11-testing.md#exercise-3--hard-ci-style-test-runner)

[`run-all-tests.sh`](run-all-tests.sh) finds every `modules/*/examples` and `modules/*/solutions/*` directory that has OpenTofu configuration (`*.tf` or `*.tofu`) **and** tests (a `tests/` directory, `*.tftest.hcl` or `*.tofutest.hcl`). In each, it runs `tofu init` and `tofu test`, then prints a summary table. It exits 1 if any directory failed and 2 on a usage error.

Directories with test files but no configuration (like [`../ex1`](../ex1/), which is meant for `-test-directory`) are skipped.

## Usage

```text
Usage: run-all-tests.sh [-v] [-f] [MODULES_DIR]

  MODULES_DIR   Course modules directory (default: ../../.. from the script)
  -v            Verbose: print the full init/test output of every directory
  -f            Fail fast: stop at the first failing directory
  -h, --help    Show this help
```

```bash
modules/11-testing/solutions/ex3/run-all-tests.sh            # all modules
modules/11-testing/solutions/ex3/run-all-tests.sh -f modules # stop at the first failure
```

Output (OpenTofu 1.13.12; the list grows as more modules get tests):

```text
==> 11-testing/examples
==> 11-testing/solutions/ex2

DIRECTORY                                     RESULT     TOFU TEST SUMMARY
---------                                     ------     -----------------
11-testing/examples                           PASS       Success! 29 passed, 0 failed.
11-testing/solutions/ex2                      PASS       Success! 7 passed, 0 failed.

2 of 2 directories passed.
```

When a directory fails, the script prints the last 30 lines of its log, marks it `FAIL` (or `INIT-FAIL` if `tofu init` failed) and keeps going unless `-f` is set.

## Design notes

- `set -euo pipefail`; each `tofu` call runs in a subshell inside `if !`, so a failing test is recorded instead of aborting the script.
- Logs go to a `mktemp -d` directory that an `EXIT` trap removes.
- `compgen -G` tests globs without enabling `nullglob` for the whole script.
- Directories are not copied: relative module sources such as `../../06-modules/...` must keep working. `tofu init` writes `.terraform/` and `.terraform.lock.hcl` in each directory, as it would by hand.
- Clean under `shellcheck`.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
