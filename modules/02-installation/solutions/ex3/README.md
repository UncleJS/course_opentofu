# Module 02 — Exercise 3 solution: provider plugin cache

[![Module](https://img.shields.io/badge/module-02%20of%2018-blue?style=flat-square)](../../02-installation.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

## Table of Contents

- [How to run](#how-to-run)
- [What you should see](#what-you-should-see)
- [Analysis](#analysis)

`versions.tf` requires the `local` and `random` providers. `tofurc.example` is a CLI configuration file that turns on the shared cache.

## How to run

```bash
mkdir -p "$HOME/.cache/opentofu/plugin-cache"
export TF_CLI_CONFIG_FILE="$PWD/tofurc.example"   # or: export TF_PLUGIN_CACHE_DIR="$HOME/.cache/opentofu/plugin-cache"
tofu init
ls -l .terraform/providers/registry.opentofu.org/hashicorp/local/*/
```

[↑ Back to TOC](#table-of-contents)

## What you should see

Real output from OpenTofu 1.13.12 (cache at `/w/cache`). Project A, empty cache:

```
- Installing hashicorp/local v2.9.1 to the shared cache directory...
- Installing hashicorp/random v3.9.1 to the shared cache directory...
- Installed hashicorp/random v3.9.1 (signed, key ID 0C0AF313E5FD9F80)
- Using hashicorp/random v3.9.1 from the shared cache directory
```

Project B, with project A's lock file copied in — nothing is downloaded:

```
- Reusing previous version of hashicorp/random from the dependency lock file
- Reusing previous version of hashicorp/local from the dependency lock file
- Detected previously-installed hashicorp/random v3.9.1 in the shared cache directory
- Using hashicorp/random v3.9.1 from the shared cache directory
- Detected previously-installed hashicorp/local v2.9.1 in the shared cache directory
- Using hashicorp/local v2.9.1 from the shared cache directory
```

Project C, no lock file — it downloads again (`Installing ... to the shared cache directory`), because without a recorded checksum OpenTofu cannot trust the cached package.

The project directory links to the cache instead of holding a copy:

```
lrwxrwxrwx    1 root     root    64 Dec 19 06:59 linux_amd64 -> /w/cache/registry.opentofu.org/hashicorp/local/2.9.1/linux_amd64
```

The cache uses the same layout as `.terraform/providers/`: `<host>/<namespace>/<type>/<version>/<os>_<arch>/` with the provider binary, plus a `<os>_<arch>.lock` file used to coordinate concurrent installs.

[↑ Back to TOC](#table-of-contents)

## Analysis

- **Most valuable** with many working directories on one machine: CI runners that init dozens of projects, monorepos, and slow or metered networks. One developer with one project gains little.
- Timings are dominated by the network: in this test each init took 14–20 s whether or not it downloaded, because the registry lookups dominated. Measure on your own network.
- Since 1.10 the cache is safe for concurrent use, so parallel CI jobs can share it.
- **Commit the lock file** so cache hits work. `plugin_cache_may_break_dependency_lock_file = true` would also stop the re-download, but it writes a lock file with only your platform's checksum, which then fails for colleagues and CI on other platforms.
- If the cache directory doesn't exist, 1.13.12 reports `There are some problems with the CLI configuration` / `The specified plugin cache dir ... cannot be opened`. Create it first.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
