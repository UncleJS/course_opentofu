<!--
SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Module 12 — Exercise 1 Solution: Dynamic blocks

[![Module](https://img.shields.io/badge/module-12%20of%2018-blue?style=flat-square)](../../12-advanced-patterns.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

[← Back to the lesson](../../12-advanced-patterns.md#exercise-1--easy-dynamic-blocks)

This directory is a copy of [`examples/`](../../examples/) plus one extra `dynamic "source"` block in `archive_file.bundle` ([`main.tf`](main.tf)). The block adds `services/<name>.json` to the zip for every **enabled** service:

```hcl
dynamic "source" {
  for_each = local.active_services # map: svc.key is the service name
  iterator = svc                   # a bare name, not a string

  content {
    filename = "services/${svc.key}.json"
    content = jsonencode({
      name     = svc.key
      port     = svc.value.port
      protocol = svc.value.protocol
      replicas = svc.value.replicas
    })
  }
}
```

Run it:

```bash
cd modules/12-advanced-patterns/solutions/ex1
tofu init
tofu apply -auto-approve
unzip -l out/dev/bundle.zip
tofu destroy -auto-approve
```

Expected archive contents with the default variables:

```text
       31  00-00-1980 00:00   README.txt
       38  00-00-1980 00:00   section-1.json
       39  00-00-1980 00:00   section-2.json
       38  00-00-1980 00:00   section-3.json
       56  00-00-1980 00:00   services/api.json
       56  00-00-1980 00:00   services/web.json
```

Answer to step 1: `archive_file` produces a single zip file. The provider cannot edit a zip in place, so any change to a `source` block is marked `# forces replacement`.

Try `-var='services={api={port=8080},web={port=3000,enabled=false}}'`: only `services/api.json` remains, because the block iterates the filtered `local.active_services`, not `var.services`.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
