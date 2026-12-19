<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

# Module 13 — Solution to Exercise 3: Custom rule for variables

[![Module](https://img.shields.io/badge/module-13%20of%2018-blue?style=flat-square)](../../13-healthcheck.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

← [Back to Module 13 — Healthcheck](../../13-healthcheck.md#exercises)

**Rule:** every `variable` block must have a non-empty `description` and a `type`.

[`check-variables.sh`](check-variables.sh) implements the rule as a standalone script, using the same block-aware `awk` approach as section 6 of `healthcheck.sh`: it follows `{` and `}` to find where each block ends, so attributes on any line of the block are found.

```bash
cd modules/13-healthcheck/solutions/ex3
./check-variables.sh ../../../04-variables-and-outputs/examples
```

Real output for a passing and a failing directory:

```text
[PASS] variables: all 7 variable(s) have a description and a type
```

```text
[FAIL] variables: 2 of 2 variable(s) break the rule:
       /v/v.tf:1: variable "a" is missing a description and type
       /v/v.tf:2: variable "b" is missing a description
```

**Adding it to `healthcheck.sh`:** create a `── 9. Variable Documentation` section before the summary, reuse the `awk` program with `"${CONFIG_FILES[@]}"` as input, and call `pass` or `fail` instead of `echo`, so the result is counted in the summary and the exit code.


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
