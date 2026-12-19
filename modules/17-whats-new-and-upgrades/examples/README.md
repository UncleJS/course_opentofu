# Module 17 Examples — What's New in OpenTofu 1.7–1.13

[![Module](https://img.shields.io/badge/module-17%20of%2018-blue?style=flat-square)](../17-whats-new-and-upgrades.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

Runnable mini-examples for [Module 17](../17-whats-new-and-upgrades.md). Each folder is a separate root module that shows one OpenTofu-only feature, with the minimum version in its name. They use only the `local` provider and `terraform_data`, and every file they write goes below the folder's own `output/`.

| Folder | Feature | Min version |
|---|---|---|
| [`v1.8-early-evaluation`](v1.8-early-evaluation/) | Variables in `backend`, module `source` and `encryption` | 1.8 (`const` 1.12) |
| [`v1.9-provider-for-each`](v1.9-provider-for-each/) | `for_each` on a provider block | 1.9 |
| [`v1.9-exclude`](v1.9-exclude/) | `-exclude`, `-exclude-file`, `-target-file` | 1.9 / 1.10 |
| [`v1.10-deprecated`](v1.10-deprecated/) | `deprecated` on module variables and outputs | 1.10 |
| [`v1.10-short-circuit`](v1.10-short-circuit/) | Short-circuit `&&`/`\|\|`, negative `element()` index | 1.10 |
| [`v1.11-ephemeral`](v1.11-ephemeral/) | Ephemeral input variables | 1.11 |
| [`v1.11-enabled`](v1.11-enabled/) | `lifecycle { enabled }` | 1.11 |
| [`v1.12-destroy-false`](v1.12-destroy-false/) | `lifecycle { destroy = false }`, variable `prevent_destroy` | 1.12 |
| [`v1.12-const`](v1.12-const/) | `const` variables | 1.12 |
| [`v1.12-json-into`](v1.12-json-into/) | `-json-into=FILE` | 1.12 |
| [`v1.12-language-block`](v1.12-language-block/) | `language { compatible_with }` | 1.12 |
| [`v1.13-convert-assume`](v1.13-convert-assume/) | `convert()`, `assumelistlength()`, `assumestringprefix()` | 1.13 |

Every folder pins `opentofu = ">= 1.13.0"` in its `language` block, because the course is tested on 1.13. The version in the folder name is when the feature first appeared.

## How to run

Run them in the course container (see [Module 02](../../02-installation/02-installation.md#container-image)), from the folder you want:

```bash
cd v1.10-short-circuit
tofu init
tofu apply
tofu destroy
```

Each folder's README lists the commands that show off its feature.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
