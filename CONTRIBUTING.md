# Contributing to the OpenTofu Course

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](LICENSE)
[![OpenTofu 1.13](https://img.shields.io/badge/OpenTofu-1.13-blue?logo=opentofu)](https://opentofu.org)
[![Contributions Welcome](https://img.shields.io/badge/Contributions-Welcome-brightgreen)](#how-to-propose-a-change)

Thank you for helping to improve the course. This page explains how to propose a change, what a lesson must contain, the rules for example code, and how to check your work before you open a pull request.

---

## Table of Contents

- [How to Propose a Change](#how-to-propose-a-change)
- [Repository Layout](#repository-layout)
- [Lesson Template](#lesson-template)
- [Example Conventions](#example-conventions)
  - [Solutions and READMEs](#solutions-and-readmes)
  - [Checker markers](#checker-markers)
- [Writing Style](#writing-style)
- [Running the Checks](#running-the-checks)
- [Licensing of Contributions](#licensing-of-contributions)

---

## How to Propose a Change

1. **Open an issue first** for anything larger than a typo: a new module, a restructure, a change in teaching approach. Say which module and section you mean and what is wrong or missing.
2. **Fork** the repository, or clone it if you have write access:
   ```bash
   git clone https://github.com/UncleJS/course_opentofu.git
   cd course_opentofu
   ```
3. **Work on the `development` branch.** Create it from your current commit if it does not exist (`git switch -c development`). Do not commit to `main`.
4. **Keep each pull request focused:** one module, or one kind of fix.
5. **Run the checks** (see [Running the Checks](#running-the-checks)) and fix every failure.
6. **Open a pull request from `development` into `main`.** Describe what changed and why, and name the modules touched. A maintainer reviews and merges it; do not merge your own pull request.

```mermaid
flowchart LR
    I[Issue] --> D[Branch: development]
    D --> C[scripts/check.sh passes]
    C --> P[Pull request into main]
    P --> R[Review]
    R --> M[Maintainer merges]
```

Facts must be true for **OpenTofu 1.13**. If you state that a command prints something, run it and paste the real output. If a feature arrived in a specific release, say which one (for example "1.11+"). Check the [OpenTofu changelog](https://github.com/opentofu/opentofu/blob/main/CHANGELOG.md) when unsure.

[↑ Back to TOC](#table-of-contents)

---

## Repository Layout

```
modules/NN-name/
├── NN-name.md          # the lesson
├── examples/           # runnable configuration, with a README.md
└── solutions/
    ├── ex1/            # one directory per exercise, each with a README.md
    ├── ex2/
    └── ex3/
```

Tooling lives in `scripts/`, the checker image in the `Containerfile`, and the Quadlet units in `quadlet/`. The [README](./README.md#repository-structure) has the full tree.

[↑ Back to TOC](#table-of-contents)

---

## Lesson Template

Every lesson is `modules/NN-name/NN-name.md` and follows this order. Look at [Module 03](./modules/03-providers-and-resources/03-providers-and-resources.md) as the model.

| Part | Requirement |
|---|---|
| `# Module NN — Title` | One H1, then the SPDX comment `<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->` |
| Badge row | Module number, difficulty, time, license (see below) |
| `## Table of Contents` | Links to every `##` and `###` heading, with GitHub-style anchors |
| `## Overview` | **Learning objectives** (a list of things the reader can do afterwards) and **Prerequisites** (earlier modules, tools, versions) |
| Content sections | Theory, then runnable examples, with real output where you show output |
| `## Exercises` | Three exercises: **Easy**, **Medium**, **Hard**, each with a goal, steps and acceptance criteria |
| `## Knowledge Check` | Five or more questions; each answer is folded in `<details><summary>Answer</summary>...</details>` |
| `## Further Reading` | Links to the official docs and tools used |
| `## Summary` | A short list or table of what the module covered |
| `## Next Module →` | A link to the next lesson and one sentence about it |
| License footer | Last thing in the file (see below) |

After every section that the table of contents lists, add this line on its own:

```markdown
[↑ Back to TOC](#table-of-contents)
```

Badge row (copy it and change the values):

```markdown
[![Module](https://img.shields.io/badge/Module-03-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Beginner-green)](.)
[![Time](https://img.shields.io/badge/Time-90%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)
```

Difficulty is Beginner (green), Intermediate (yellow) or Advanced (red). Do not add CI badges to lessons.

Footer (the last lines of every Markdown file in the course):

```markdown
---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
```

The footer links to the license on gnu.org, so it is the same in every file. The license badge links to the `LICENSE` file, and its relative path depends on how deep the file is: `LICENSE` at the repository root, `../../LICENSE` in a lesson. Source files (`.sh`, `.rego`, `.py`, `Containerfile`) start with `SPDX-License-Identifier: AGPL-3.0-or-later` and `Copyright (C) 2026 UncleJS`.

When you add a module, also update: the module table and learning paths in the [README](./README.md), the previous lesson's **Next Module** section, and the [Glossary](./GLOSSARY.md) for any new term.

[↑ Back to TOC](#table-of-contents)

---

## Example Conventions

Examples must run **offline** and leave nothing behind.

- **Providers:** use `local`, `random` and the built-in `terraform_data`. Module 08 also uses `archive`. The `null` provider appears only as a legacy comparison (modules 03, 12 and 16). Cloud providers may appear only in text, clearly marked "illustrative", never in a directory the checker runs.
- **Version declaration:** every example and solution root has a top-level `language { compatible_with { opentofu = ">= 1.13.0" } }` block in `versions.tf`. Do **not** put `required_version` in a `.tf` file: OpenTofu ignores it since 1.12, and the `conventions` check fails on it.
  ```hcl
  language {
    compatible_with {
      opentofu = ">= 1.13.0"
    }
  }

  terraform {
    required_providers {
      local = {
        source  = "hashicorp/local"
        version = "~> 2.5"
      }
    }
  }
  ```
- **Pin providers** with `version` constraints and commit `.terraform.lock.hcl`.
- **`terraform_data`, not `null_resource`,** for triggers, dependency anchors and provisioners.
- **Write below the example directory** (for example `./output`), never to absolute paths, and never use `timestamp()` where a stable plan matters.
- **No secrets.** Use obviously fake values (`NOT-A-SECRET`).
- **Format** with `tofu fmt -recursive`. No tabs, no trailing whitespace.
- **SPDX header** on shell scripts and other code files: `SPDX-License-Identifier: AGPL-3.0-or-later`.

### Solutions and READMEs

- Each exercise has `solutions/exN/` with the files needed to run it and a `README.md` that links back to the exercise anchor, explains the idea, and shows how to run it.
- Each `examples/` directory has a `README.md` with a table of files and what each shows.
- Every directory that holds configuration is a root module that the checker initialises, validates and plans on its own.

### Checker markers

Place these empty or small files in an example or solution directory to change how `scripts/check-course.sh` treats it:

| Marker | Use it when |
|---|---|
| `.course-check-noplan` | The configuration validates but cannot plan offline or without extra input |
| `.course-check-apply` | The configuration is safe to `apply` and `destroy` in the container |
| `.course-check.tfvars` | The configuration needs variable values; the file is passed as `-var-file` |

Broken configurations for module 14 live in `modules/14-troubleshooting/examples/broken/NAME/`. Their `README.md` declares the expected failure with two HTML comments that the `broken` check reads:

```markdown
<!-- expected-stage: plan -->
<!-- expected-error: the exact text that appears in the error -->
```

[↑ Back to TOC](#table-of-contents)

---

## Writing Style

- Write for a learner who has not seen the topic. Explain a term the first time you use it and link it in the [Glossary](./GLOSSARY.md).
- Prefer short sentences and active voice. Show a command, then its real output, then what it means.
- Mark version-specific features with the release that added them (for example "OpenTofu 1.12+").
- **Diagrams are Mermaid only.** Use a fenced `mermaid` block (`flowchart`, `sequenceDiagram`, `stateDiagram-v2`, `erDiagram`, ...). Never draw boxes and arrows with ASCII or box-drawing characters. Plain code blocks are for code, commands, configuration, output and directory trees.
- **Dates and times** are written `yyyy-MM-dd` and `yyyy-MM-dd HH:mm:ss` (24-hour). Never `11/08/2026` or AM/PM. Machine-readable data uses full ISO 8601 (`2026-11-08T14:05:09Z`).
- **Containers use Podman, never Docker.** Show `podman` commands only, rootless, with named volumes and no bind mounts. `ghcr.io/opentofu/opentofu` images have `tofu` as their entrypoint, so run `podman run --rm ghcr.io/opentofu/opentofu:1.13.12 plan`, not `... tofu plan`.
- Do not put AI or tool attribution in any file, commit message or pull request.

[↑ Back to TOC](#table-of-contents)

---

## Running the Checks

Run the full check before every pull request. It needs only rootless Podman:

```bash
scripts/check.sh
```

Use the arguments to iterate faster while you work:

```bash
scripts/check.sh --only fmt                     # formatting
scripts/check.sh --only validate --module 05    # init, validate and plan for module 05
scripts/check.sh --only links                   # Markdown links and anchors
```

The steps are `fmt`, `validate`, `test`, `broken`, `shellcheck`, `actionlint`, `conftest`, `links` and `conventions`. The [README](./README.md#validating-the-course) explains each one, and `scripts/check-course.sh --help` lists them. The same command runs in GitHub Actions (`.github/workflows/course-check.yml`) on every push and pull request, and a pull request cannot be accepted while it fails.

If you change `scripts/`, the `Containerfile` or the Quadlet units, keep the README section on the scripts correct, and make sure `scripts/uninstall.sh --purge --remove-quadlets` still removes everything the scripts created.

[↑ Back to TOC](#table-of-contents)

---

## Licensing of Contributions

The course is licensed under the [GNU AGPL v3.0 or later](./LICENSE) (`AGPL-3.0-or-later`). By submitting a pull request you agree that your contribution is licensed under the same terms, and that you have the right to submit it. Do not copy text or code from sources whose license does not allow this. Give credit for ideas or material you adapt, and link to the source.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
