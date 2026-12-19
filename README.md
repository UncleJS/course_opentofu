# OpenTofu: Beginner to Advanced

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](LICENSE)
[![OpenTofu 1.13](https://img.shields.io/badge/OpenTofu-1.13-blue?logo=opentofu)](https://opentofu.org)
[![Modules](https://img.shields.io/badge/Modules-18-orange)](./modules/)
[![Level](https://img.shields.io/badge/Level-Beginner%20%E2%86%92%20Advanced-purple)](#modules)
[![Course check](https://github.com/UncleJS/course_opentofu/actions/workflows/course-check.yml/badge.svg?branch=development)](https://github.com/UncleJS/course_opentofu/actions/workflows/course-check.yml)
[![Contributions Welcome](https://img.shields.io/badge/Contributions-Welcome-brightgreen)](./CONTRIBUTING.md)

A hands-on course that takes you from your first `tofu apply` to state encryption, CI/CD pipelines, policy as code and a Terraform migration, using [OpenTofu](https://opentofu.org) 1.13, the open-source Infrastructure as Code tool.

Every example runs offline with the `local`, `random` and built-in `terraform_data` providers (plus `archive` in module 08). No cloud account is needed.

---

## Table of Contents

- [Course Overview](#course-overview)
- [Who Is This Course For?](#who-is-this-course-for)
- [Prerequisites](#prerequisites)
- [How to Use This Course](#how-to-use-this-course)
  - [Suggested pacing](#suggested-pacing)
- [Learning Paths](#learning-paths)
- [Modules](#modules)
  - [Core (01–14)](#core-0114)
  - [Professional (15–17)](#professional-1517)
  - [Capstone (18)](#capstone-18)
- [Repository Structure](#repository-structure)
- [Quick Start](#quick-start)
- [Validating the Course](#validating-the-course)
  - [Requirements](#requirements)
  - [The scripts](#the-scripts)
  - [What `check-course.sh` checks](#what-check-coursesh-checks)
  - [Continuous integration](#continuous-integration)
- [Reference Material](#reference-material)
- [Contributing](#contributing)
- [License](#license)

---

## Course Overview

OpenTofu is the community-driven, open-source fork of Terraform, maintained under the Linux Foundation. This course teaches it from the ground up and targets **OpenTofu 1.13** (the examples were verified with 1.13.12). You will learn how to:

- Declare, plan and apply infrastructure with HCL, and understand the dependency graph behind it
- Manage state, backends, workspaces and remote state, and encrypt state and plans
- Build reusable modules and use functions, expressions and dynamic blocks
- Test configurations with `tofu test`, mocks and policy as code
- Run OpenTofu in CI/CD with saved plans, OIDC credentials and drift detection
- Refactor safely with `moved`, `removed` and `import`, and use ephemeral values and write-only attributes
- Migrate from Terraform and upgrade between OpenTofu releases
- Put it all together in a capstone project

The course is **self-contained**: each module explains the theory, shows runnable examples, and ends with three exercises (Easy, Medium, Hard), a knowledge check and a summary. Every module directory has `examples/` and `solutions/`.

[↑ Back to TOC](#table-of-contents)

---

## Who Is This Course For?

| Persona | Starting Point | Recommended Path |
|---|---|---|
| **Sysadmin / Ops** | Comfortable with the CLI, new to IaC | Modules 01 → 14 in order, then 15 |
| **Developer** | Familiar with code, new to infrastructure | Skim 01–02, then 03–08, 11 and 12 |
| **DevOps / Platform engineer** | Some Terraform or IaC experience | Start at 05, revisit earlier modules as needed |
| **Terraform user** | Already runs Terraform in production | Module 16, then 15 and 17 |
| **Team lead / Architect** | Evaluating OpenTofu for a team | Modules 01, 05, 06, 09, 10, 15, 16 |

[↑ Back to TOC](#table-of-contents)

---

## Prerequisites

- Basic command-line (terminal) familiarity
- A text editor (VS Code recommended)
- Git installed
- Rootless [Podman](https://podman.io) if you want to run the course checks (see [Validating the Course](#validating-the-course))
- No cloud account: all exercises use local providers
- No prior Terraform or OpenTofu experience for modules 01–04

[↑ Back to TOC](#table-of-contents)

---

## How to Use This Course

1. **Clone this repository** and work through the modules in numeric order.
2. **Read the lesson** (`modules/NN-name/NN-name.md`) before opening any `.tf` files.
3. **Run the examples** in the module's `examples/` directory. Each has its own `README.md`.
4. **Do the exercises.** There are three per module (Easy, Medium, Hard). Try them before you open `solutions/exN/`.
5. **Answer the Knowledge Check** at the end of each lesson. The answers are folded under each question.
6. **Look things up** in the [Glossary](./GLOSSARY.md) and the [Cheat Sheet](./CHEATSHEET.md).
7. **Use Module 13 (Healthcheck)** to audit a configuration, and **Module 14 (Troubleshooting)** when something goes wrong.

### Suggested pacing

| Block | Modules | Time |
|---|---|---|
| Beginner | 01–04 | about 4.5 hours |
| Intermediate | 05–08 | about 7 hours |
| Advanced | 09–12 | about 8 hours |
| Operations | 13–14 | about 2 hours |
| Professional | 15–17 | about 6 hours |
| Capstone | 18 | about 8 hours |

[↑ Back to TOC](#table-of-contents)

---

## Learning Paths

```mermaid
flowchart TD
    A[01-04 Foundations] --> B[05-08 Core skills]
    B --> C[09-12 Advanced]
    C --> D[13-14 Operate and debug]
    D --> E[15 Security and policy]
    E --> F[16 Migrating from Terraform]
    F --> G[17 What's new and upgrades]
    G --> H[18 Capstone]
    T[Terraform user] -.-> F
```

| Path | Modules | Who it fits |
|---|---|---|
| **Full course** | 01 → 18 | Everyone new to OpenTofu |
| **Fast track** | 01, 03, 04, 05, 06, 10, 11, 18 | Developers who need working pipelines quickly |
| **Terraform migrator** | 16, then 15, 17, and 05, 09 as needed | Terraform users moving to OpenTofu |
| **Security focus** | 04, 05, 09, 10, 15 | Security and platform engineers |
| **Upgrade only** | 17 | Existing OpenTofu users moving to 1.13 |

[↑ Back to TOC](#table-of-contents)

---

## Modules

### Core (01–14)

| # | Module | Level | Time | Topics |
|---|---|---|---|---|
| 01 | [Introduction to OpenTofu](./modules/01-introduction/01-introduction.md) | ![Beginner](https://img.shields.io/badge/Beginner-green) | 45 min | IaC concepts, OpenTofu vs Terraform, the dependency graph, core workflow, HCL primer |
| 02 | [Installation & Setup](./modules/02-installation/02-installation.md) | ![Beginner](https://img.shields.io/badge/Beginner-green) | 45 min | Install methods, version pinning and the `language` block, lock file, plugin cache, CLI config, environment variables |
| 03 | [Providers & Resources](./modules/03-providers-and-resources/03-providers-and-resources.md) | ![Beginner](https://img.shields.io/badge/Beginner-green) | 90 min | Providers, `terraform_data`, provisioners, `local` and `random`, meta-arguments, lifecycle, data sources |
| 04 | [Variables & Outputs](./modules/04-variables-and-outputs/04-variables-and-outputs.md) | ![Beginner](https://img.shields.io/badge/Beginner-green) | 90 min | Types, validation, locals, sensitive, ephemeral and write-only values, `deprecated`, `const`, early evaluation |
| 05 | [State Management](./modules/05-state-management/05-state-management.md) | ![Intermediate](https://img.shields.io/badge/Intermediate-yellow) | 120 min | State internals, locking, `state` commands, `moved`/`removed`/`import`, `-replace`, `-target`/`-exclude`, drift |
| 06 | [Modules](./modules/06-modules/06-modules.md) | ![Intermediate](https://img.shields.io/badge/Intermediate-yellow) | 120 min | Sources incl. OCI, versioning, composition, `for_each` on modules, provider passing |
| 07 | [Workspaces](./modules/07-workspaces/07-workspaces.md) | ![Intermediate](https://img.shields.io/badge/Intermediate-yellow) | 75 min | Workspace commands, per-workspace config, limitations, alternatives |
| 08 | [Functions & Expressions](./modules/08-functions-and-expressions/08-functions-and-expressions.md) | ![Intermediate](https://img.shields.io/badge/Intermediate-yellow) | 90 min | Built-in functions, `for` expressions, `templatefile`, `dynamic`, `try`/`can`, `assume*` |
| 09 | [Backends & Remote State](./modules/09-backends-and-remote-state/09-backends-and-remote-state.md) | ![Advanced](https://img.shields.io/badge/Advanced-red) | 120 min | HTTP and S3 backends, `use_lockfile`, SeaweedFS lab, migration, `terraform_remote_state`, encryption basics |
| 10 | [CI/CD Integration](./modules/10-cicd-integration/10-cicd-integration.md) | ![Advanced](https://img.shields.io/badge/Advanced-red) | 90 min | Pipeline design, GitHub Actions, GitLab CI, saved plans, OIDC, drift jobs, Atlantis |
| 11 | [Testing](./modules/11-testing/11-testing.md) | ![Advanced](https://img.shields.io/badge/Advanced-red) | 120 min | `tofu test`, `expect_failures`, mocks and overrides, tflint, Terratest, policy as code |
| 12 | [Advanced Patterns](./modules/12-advanced-patterns/12-advanced-patterns.md) | ![Advanced](https://img.shields.io/badge/Advanced-red) | 150 min | `dynamic`, advanced lifecycle, `check` blocks, `moved`/`removed`, bulk import, ephemeral values, DAG internals |
| 13 | [Healthcheck](./modules/13-healthcheck/13-healthcheck.md) | ![Intermediate](https://img.shields.io/badge/Intermediate-yellow) | 60 min | A healthcheck script, security smells, state health, version and lock-file hygiene |
| 14 | [Troubleshooting](./modules/14-troubleshooting/14-troubleshooting.md) | ![Intermediate](https://img.shields.io/badge/Intermediate-yellow) | 75 min | Debug method, broken-config catalogue, error table, state recovery, `TF_LOG` |

### Professional (15–17)

| # | Module | Level | Time | Topics |
|---|---|---|---|---|
| 15 | [Security & Policy as Code](./modules/15-security-and-policy/15-security-and-policy.md) | ![Advanced](https://img.shields.io/badge/Advanced-red) | 150 min | Threat model, state and plan encryption in depth, `TF_ENCRYPTION`, Conftest policies, supply chain, hardened CI |
| 16 | [Migrating from Terraform](./modules/16-migrating-from-terraform/16-migrating-from-terraform.md) | ![Intermediate/Advanced](https://img.shields.io/badge/Intermediate%2FAdvanced-orange) | 120 min | Compatibility, registry remap, runbook, rollback, mixed estates, common errors |
| 17 | [What's New & Upgrading OpenTofu](./modules/17-whats-new-and-upgrades/17-whats-new-and-upgrades.md) | ![Intermediate](https://img.shields.io/badge/Intermediate-yellow) | 90 min | Features of 1.6 to 1.13, feature detection, upgrade runbook, gotchas |

### Capstone (18)

| # | Module | Level | Time | Topics |
|---|---|---|---|---|
| 18 | [Capstone Project](./modules/18-capstone/18-capstone.md) | ![Advanced](https://img.shields.io/badge/Advanced-red) | 480 min | A complete project that combines modules, testing, encryption, policy and CI |

Reference material: [Glossary](./GLOSSARY.md), [Cheat Sheet](./CHEATSHEET.md), [Contributing](./CONTRIBUTING.md).

[↑ Back to TOC](#table-of-contents)

---

## Repository Structure

```
course_opentofu/
├── README.md              # This file
├── GLOSSARY.md            # IaC and OpenTofu terms, linked to the lessons
├── CHEATSHEET.md          # Commands, flags and HCL snippets for OpenTofu 1.13
├── CONTRIBUTING.md        # How to propose changes
├── LICENSE                # GNU AGPL v3 (full text)
├── Containerfile          # Checker image: OpenTofu 1.13 plus shellcheck, actionlint, conftest, lychee
├── .github/
│   └── workflows/
│       └── course-check.yml   # CI: runs scripts/check.sh
├── quadlet/               # Quadlet units (.build, .container, .volume) for rootless Podman
├── scripts/               # install, build, start, stop, restart, uninstall, check
└── modules/
    ├── 01-introduction/
    │   ├── 01-introduction.md # The lesson (each module: NN-name/NN-name.md)
    │   ├── examples/          # Runnable configuration, with its own README.md
    │   └── solutions/         # ex1/, ex2/, ex3/: one solution per exercise
    ├── 02-installation/
    ├── ...
    ├── 14-troubleshooting/
    │   └── examples/
    │       └── broken/        # Intentionally broken configurations
    ├── 15-security-and-policy/
    ├── 16-migrating-from-terraform/
    ├── 17-whats-new-and-upgrades/
    └── 18-capstone/
```

[↑ Back to TOC](#table-of-contents)

---

## Quick Start

**1. Install OpenTofu** (module 02 covers every method, including version managers and signature checks).

The official installer script sets up the package repository for you. Download it and read it before you run it:

```bash
curl --proto '=https' --tlsv1.2 -fsSL https://get.opentofu.org/install-opentofu.sh -o install-opentofu.sh
less install-opentofu.sh
chmod +x install-opentofu.sh
./install-opentofu.sh --install-method deb   # Debian / Ubuntu (use rpm for RHEL / Fedora)
tofu version
```

Other options: `brew install opentofu` (macOS), `winget install --exact --id=OpenTofu.Tofu` (Windows), or `apt` after you have added the OpenTofu repository (the installer does that step; the manual steps are in [Module 02](./modules/02-installation/02-installation.md#package-managers)).

**No install at all:** run OpenTofu in a rootless Podman container. The image entrypoint is already `tofu`, so you pass only the subcommand:

```bash
podman run --rm ghcr.io/opentofu/opentofu:1.13.12 version
```

**2. Clone this repository**

```bash
git clone https://github.com/UncleJS/course_opentofu.git
cd course_opentofu
```

**3. Run the first example**

```bash
cd modules/03-providers-and-resources/examples
tofu init
tofu plan
tofu apply
tofu destroy
```

Providers are published in the [OpenTofu Registry](https://search.opentofu.org); search there for any provider or module.

[↑ Back to TOC](#table-of-contents)

---

## Validating the Course

Every example, solution, test and link in this repository is checked by one script, `scripts/check-course.sh`. It runs **inside a container** (see the `Containerfile`), so nothing is installed on your host except rootless Podman. Docker is not used.

### Requirements

- Rootless Podman (`podman info --format '{{.Host.Security.Rootless}}'` prints `true`)
- For the Quadlet scripts only: a systemd user session (`systemctl --user`)

### The scripts

All scripts work from any directory, support `-h` / `--help` and only call `podman` and `systemctl --user`.

| Script | What it does |
|---|---|
| `scripts/check.sh [args]` | Builds the image and runs the checks once. Passes its arguments to `check-course.sh` (for example `--only fmt --module 05`). Uses the named volume `course-opentofu-plugincache` as provider cache. Does not need the Quadlet units. The exit code is the checker's exit code. |
| `scripts/install.sh` | Builds the image and copies `quadlet/*` to `~/.config/containers/systemd/`, then runs `systemctl --user daemon-reload`. |
| `scripts/build.sh` | Builds or rebuilds `localhost/course-opentofu-check:latest`. Extra arguments go to `podman build`. |
| `scripts/start.sh` | Starts the `course-opentofu-check.service` one-shot unit, prints the run output and exits non-zero if any check failed. Run `install.sh` first. |
| `scripts/stop.sh` | Stops the service and clears its failed state. |
| `scripts/restart.sh` | Runs `stop.sh`, then `start.sh`. |
| `scripts/uninstall.sh` | Stops the service and removes the containers, images, build cache and pulled base images. Volumes and Quadlet units are kept unless you pass a flag (see below). |

`uninstall.sh` flags (they can be combined):

| Flag | Also removes |
|---|---|
| `--purge` | The plugin cache volume `course-opentofu-plugincache` |
| `--remove-quadlets` | The Quadlet units from `~/.config/containers/systemd/` |

`scripts/uninstall.sh --purge --remove-quadlets` leaves nothing of the course in Podman storage or systemd.

```bash
scripts/check.sh                          # everything
scripts/check.sh --only fmt               # one step
scripts/check.sh --module 05              # one module
scripts/check.sh --only validate --module 11

scripts/install.sh && scripts/start.sh    # the Quadlet way
scripts/uninstall.sh --purge --remove-quadlets
```

### What `check-course.sh` checks

`check-course.sh [--only <step>] [--module <NN>]` runs these steps in order. `--module NN` limits the module-based steps to `modules/NN-*`.

| Step | Checks |
|---|---|
| `fmt` | `tofu fmt -check -recursive` on every configuration directory |
| `validate` | `tofu init`, `tofu validate`, then `tofu plan` for every example and solution; with the `.course-check-apply` marker also `apply` and `destroy` |
| `test` | `tofu test` in every directory that has `tests/` or `*.tftest.hcl` |
| `broken` | Each configuration in `14-troubleshooting/examples/broken/` must fail at the stage and with the error its `README.md` declares |
| `shellcheck` | All `*.sh` files |
| `actionlint` | GitHub workflow files |
| `conftest` | `conftest verify` for directories with `policy/*_test.rego` |
| `links` | `lychee --offline` over all Markdown files: relative links and `#anchors` |
| `conventions` | No `required_version` in `.tf` files; every example and solution root declares `language { compatible_with { ... } }` |

Marker files in an example directory change how it is checked:

| Marker | Effect |
|---|---|
| `.course-check-noplan` | Run `init` and `validate` only; skip `plan` (for configurations that cannot plan offline) |
| `.course-check-apply` | Also run `apply` and `destroy` after a successful `plan` |
| `.course-check.tfvars` | Passed as `-var-file` to every command, to supply required variables |

### Continuous integration

`.github/workflows/course-check.yml` (the badge at the top of this file) runs `scripts/check.sh` on every push and pull request to `development` and `main`, and on manual dispatch. Run the same command locally before you open a pull request.

[↑ Back to TOC](#table-of-contents)

---

## Reference Material

| File | Contents |
|---|---|
| [GLOSSARY.md](./GLOSSARY.md) | Every term used in the course, with a link to the section that teaches it |
| [CHEATSHEET.md](./CHEATSHEET.md) | Commands, flags, environment variables and HCL snippets for OpenTofu 1.13 |
| [CONTRIBUTING.md](./CONTRIBUTING.md) | How to propose changes, the lesson template and the example conventions |

[↑ Back to TOC](#table-of-contents)

---

## Contributing

Contributions are welcome. Work on the `development` branch, run `scripts/check.sh`, and open a pull request into `main`. The full rules, the lesson template and the example conventions are in [CONTRIBUTING.md](./CONTRIBUTING.md).

[↑ Back to TOC](#table-of-contents)

---

## License

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](LICENSE)

Copyright (C) 2026 UncleJS. This program is free software: you can redistribute it and/or modify it under the terms of the GNU Affero General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This course, its lessons and its example code are distributed in the hope that they will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU Affero General Public License for more details.

→ [Full license text](./LICENSE) (SPDX: `AGPL-3.0-or-later`)

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
