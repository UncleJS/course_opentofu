<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

# Module 14 — Exercise Solutions

[![Module](https://img.shields.io/badge/module-14%20of%2018-blue?style=flat-square)](../14-troubleshooting.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

← [Back to Module 14 — Troubleshooting](../14-troubleshooting.md#exercises)

Each `exN/` directory is the fixed version of the matching broken configuration. Every one passes `tofu fmt -check`, `init`, `validate`, `plan`, `apply` and `destroy`.

| Exercise | Broken | Fixed |
|---|---|---|
| 1 | [`01-typo-reference`](../examples/broken/01-typo-reference/) | [`ex1/`](ex1/) |
| 2 | [`02-circular-dependency`](../examples/broken/02-circular-dependency/) | [`ex2/`](ex2/) |
| 3 | [`03-missing-required`](../examples/broken/03-missing-required/) | [`ex3/`](ex3/) |
| 4 | [`04-type-mismatch`](../examples/broken/04-type-mismatch/) | [`ex4/`](ex4/) |
| 5 | [`05-invalid-count`](../examples/broken/05-invalid-count/) | [`ex5/`](ex5/) |
| 6 | [`06-bad-backend`](../examples/broken/06-bad-backend/) | [`ex6/`](ex6/) |
| 7 | [`07-unknown-for-each-keys`](../examples/broken/07-unknown-for-each-keys/) | [`ex7/`](ex7/) |
| 8 | [`08-sensitive-for-each`](../examples/broken/08-sensitive-for-each/) | [`ex8/`](ex8/) |
| 9 | [`09-missing-provider-alias`](../examples/broken/09-missing-provider-alias/) | [`ex9/`](ex9/) |
| 10 | [`10-lock-file-mismatch`](../examples/broken/10-lock-file-mismatch/) | [`ex10/`](ex10/) |
| 11 | [`11-missing-argument`](../examples/broken/11-missing-argument/) | [`ex11/`](ex11/) |
| 12 | [`stale-plan`](../examples/stale-plan/) | No fix needed: run `demo.sh`; the answer is in its README |


---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
