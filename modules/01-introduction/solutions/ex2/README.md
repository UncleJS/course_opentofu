# Module 01 — Exercise 2 solution: the dependency graph

[![Module](https://img.shields.io/badge/module-01%20of%2018-blue?style=flat-square)](../../01-introduction.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

## Table of Contents

- [The graph](#the-graph)
- [Answers](#answers)
- [Check it with OpenTofu](#check-it-with-opentofu)

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

This directory turns the Exercise 2 pseudocode into real configuration, so you can check your hand-drawn graph against what OpenTofu builds.

## The graph

```mermaid
flowchart LR
    A["A: random_pet.app_name"] --> B["B: local_file.config"] --> C["C: local_file.readme"] --> D["D: terraform_data.validate"]
    B -. "depends_on" .-> D
    E["E: random_string.token"]
```

[↑ Back to TOC](#table-of-contents)

## Answers

1. **Created in parallel on the first apply:** A (`random_pet.app_name`) and E (`random_string.token`). Neither depends on anything.
2. **Created last:** D (`terraform_data.validate`). It waits for both B and C.
3. **If B fails:** C and D are blocked (C references B, D depends on B and C). A and E are unaffected; if they already succeeded, they stay in state.
4. **Minimum number of waves: 4.** Wave 1: A and E. Wave 2: B. Wave 3: C. Wave 4: D.

[↑ Back to TOC](#table-of-contents)

## Check it with OpenTofu

Needs OpenTofu 1.13 or later. From this directory:

```bash
tofu init
tofu graph
tofu apply
tofu destroy
```

The resource-to-resource edges in the real `tofu graph` output (each arrow reads "depends on"):

```text
"[root] local_file.config (expand)" -> "[root] random_pet.app_name (expand)"
"[root] local_file.readme (expand)" -> "[root] local_file.config (expand)"
"[root] terraform_data.validate (expand)" -> "[root] local_file.readme (expand)"
```

There is no separate edge from D to B, even though `depends_on` lists `local_file.config`. `tofu graph` removes edges that are already implied by a longer path (D → C → B), so the order is the same. Your hand-drawn graph may keep the dotted D → B edge; both are correct.

The creation order in a real `tofu apply` run (your names and IDs will differ):

```text
random_pet.app_name: Creating...
random_string.token: Creating...
random_pet.app_name: Creation complete after 0s [id=big-ghoul]
random_string.token: Creation complete after 0s [id=NfdoFFhhRX3SxlPe]
local_file.config: Creating...
local_file.config: Creation complete after 0s [id=371f66fcd15562f550fbf865b0e16294531fc61d]
local_file.readme: Creating...
local_file.readme: Creation complete after 0s [id=4c10b9684b6eb5caa926a7c6804ab5ca85c0353c]
terraform_data.validate: Creating...
terraform_data.validate: Creation complete after 0s [id=160c35ac-2daf-ee49-cbd9-6824f3477ba2]

Apply complete! Resources: 5 added, 0 changed, 0 destroyed.
```

A and E start together; B, C and D follow one after another. Because these resources are created almost instantly, the exact interleaving of A and E can vary between runs.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
