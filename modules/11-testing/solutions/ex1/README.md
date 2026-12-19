<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 11 — Exercise 1 Solution: Run and extend the example tests

[![Module](https://img.shields.io/badge/module-11%20of%2018-blue?style=flat-square)](../../11-testing.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

[← Back to the lesson](../../11-testing.md#exercise-1--easy-run-and-extend-the-example-tests)

[`prod_paths.tftest.hcl`](prod_paths.tftest.hcl) applies the module 11 example with `environment = "prod"` and `file_count = 3` and asserts that:

- `output.environment` is `prod`
- every `service_paths` value contains `/prod/`
- the keys are exactly `svc-01`, `svc-02`, `svc-03`

`file_count = 3` also keeps the `prod_redundancy` check block happy. With `file_count = 1` the run would fail on the check.

## Run it

The test file lives outside `examples/tests/`, so point `-test-directory` at it. The path is relative to the current directory:

```bash
cd modules/11-testing/examples
tofu init
tofu test -test-directory=../solutions/ex1
```

Output (OpenTofu 1.13.12):

```text
../solutions/ex1/prod_paths.tftest.hcl... pass
  run "prod_paths_are_namespaced"... pass

Success! 1 passed, 0 failed.
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
