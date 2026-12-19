# Module 01 — Example: a dependency graph you can see

[![Module](https://img.shields.io/badge/module-01%20of%2018-blue?style=flat-square)](../01-introduction.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

A tiny configuration that shows how OpenTofu builds and walks its dependency graph (DAG). It only creates local files and random values, so it needs no cloud account.

## What it shows

- `random_pet.name` and `random_string.suffix` have no dependencies, so they are created in parallel.
- `local_file.config` references `random_pet.name.id`, an **implicit dependency**.
- `terraform_data.notify` references `local_file.config`, so it is created last. `terraform_data` is built into OpenTofu; it needs no provider download.
- Files are written under `var.output_dir` (default `output`); the `config_path` output uses `abspath()` to print the full path.

```mermaid
flowchart LR
    pet["random_pet.name"] --> config["local_file.config"] --> notify["terraform_data.notify"]
    suffix["random_string.suffix"]
```

## How to run

Needs OpenTofu 1.13 or later (see [Module 02](../../02-installation/02-installation.md)). From this directory:

```bash
tofu init                 # download the local and random providers
tofu plan -out=tfplan     # preview the 4 resources and save the plan
tofu apply tfplan         # apply exactly that plan
tofu graph                # print the graph in DOT format
tofu destroy              # clean up (removes output/app.conf too)
```

In the `tofu apply` output, `random_pet.name` and `random_string.suffix` both start `Creating...` before `local_file.config` does. To draw the graph as an image you need Graphviz: `tofu graph | dot -Tsvg > graph.svg`.

Delete `tfplan` when you are done: plan files contain every planned value in plaintext.

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
