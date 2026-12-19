<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 12 — Exercise 3 Solution: Guard rails

[![Module](https://img.shields.io/badge/module-12%20of%2018-blue?style=flat-square)](../../12-advanced-patterns.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

[← Back to the lesson](../../12-advanced-patterns.md#exercise-3--hard-guard-rails)

Compared with [`examples/`](../../examples/), this solution adds:

- a **precondition** and a **postcondition** in the `lifecycle` of `archive_file.bundle` ([`main.tf`](main.tf));
- a **`check "config_on_disk"`** block with a scoped `data "local_file"` ([`checks.tf`](checks.tf)).

Run the commands from the lesson inside this directory. These are the results you should see:

| Command | Result |
|---|---|
| `tofu plan` on a clean directory | Plan succeeds; `Warning: Read local file data source error ... no such file or directory` from the check |
| `apply -var environment=prod` | `Error: Resource precondition failed` (existing `approved_by` rule) |
| `apply -var environment=prod -var approved_by=alice` | Succeeds |
| `plan ... -var max_bundle_bytes=100` | `Error: Resource postcondition failed`, `Bundle is 665 bytes, above the 100-byte limit.` |
| `plan ... -var='services={api={port=0}}'` | `Error: Resource precondition failed`, `Every enabled service needs a port > 0 before it can be bundled.` |
| Tamper with `out/prod/dynamic-config.json`, then `plan` | `Warning: Check block assertion failed`, plan still succeeds |

## Why the postcondition fails at plan time

On the first plan `self.output_size` is unknown, so the postcondition is checked after apply. Once the bundle is in state, later plans already know the value and evaluate the condition during plan. Conditions run as soon as their inputs are known.

## Why the check reads the file by path

If the scoped data source used `filename = local_file.dynamic_config.filename`, it would depend on that resource. Whenever the resource has pending changes, the read is deferred to apply time and the plan only says `Warning: Check block assertion known after apply`. Building the path from `local.env_dir` keeps the check independent.

A scoped data source in a `check` is always planned as a read (`(config will be reloaded to verify a check block)`). As a result, `tofu plan -detailed-exitcode` returns `2` here even when no resource changes.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
