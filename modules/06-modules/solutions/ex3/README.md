# Module 06 — Exercise 3 solution

[![Module](https://img.shields.io/badge/module-06%20of%2018-blue?style=flat-square)](../../06-modules.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

Two layers of modules:

```mermaid
flowchart LR
  root["root module<br/>for_each = environments"] --> env["modules/environment<br/>manifest + created_at"]
  env --> fs["ex1/modules/file-set<br/>one file per key"]
```

```bash
tofu init
tofu apply
cat output/prod/environment-manifest.json
tofu plan            # No changes: created_at is stored once in terraform_data
```

Test the precondition:

```bash
tofu plan -var 'manifest_filename=Manifest File.JSON'
# Error: Module output value precondition failed
```

Why not `fileexists()`? On the first plan the manifest does not exist yet, so a `fileexists()` precondition would always fail before the first apply. Check something that is known at plan time (the name), or use a `postcondition` / `check` block for facts that only exist after apply (see [Module 12](../../../12-advanced-patterns/12-advanced-patterns.md)).

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
