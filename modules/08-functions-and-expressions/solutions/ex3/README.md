# Module 08 — Exercise 3 solution

[![Module](https://img.shields.io/badge/module-08%20of%2018-blue?style=flat-square)](../../08-functions-and-expressions.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

A nested `app_topology` variable is flattened into service instances, ports per service and a list of networks, each written as JSON. A `dynamic "source"` block in the `archive_file` data source (offline `hashicorp/archive` provider) bundles one `.env` file per instance.

```bash
tofu init
tofu apply
unzip -l output/instances.zip
```

Try it:

- Set one port to `70000` with `-var` or a `.tfvars` file: the `validation` block rejects it.
- Change `replicas` and watch `instance_ids`, `ports_by_service` and the zip change together.

Key techniques: nested `for` + `flatten()` to build a flat list, `range()` for replicas, `merge([...]...)` to combine a list of maps, and `sort(distinct(...))` for a stable set.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
