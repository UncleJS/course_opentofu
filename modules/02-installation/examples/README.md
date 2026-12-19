# Module 02 — Example: Hello, OpenTofu

[![Module](https://img.shields.io/badge/module-02%20of%2018-blue?style=flat-square)](../02-installation.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../LICENSE)

The smallest useful configuration: it declares the OpenTofu and provider versions, creates a random name and writes a greeting to a local file. Use it to check your installation and to see what `tofu init` creates.

| File | What it shows |
|---|---|
| `versions.tf` | The OpenTofu constraint in a `language` block (OpenTofu 1.12+ ignores `required_version` in `.tf` files) and the `local`/`random` provider constraints |
| `variables.tf` | `output_dir`, default `output` (relative to where you run `tofu`) |
| `main.tf` | `random_pet.name` and `local_file.hello`, which depends on it |
| `outputs.tf` | The greeting, and the file path made absolute with `abspath()` |

## How to run

```bash
tofu init      # creates .terraform/ and .terraform.lock.hcl
tofu plan
tofu apply     # type yes
tofu output
cat output/hello.txt
tofu destroy   # type yes
```

With rootless Podman instead of a local install (mounts this directory; see the lesson for the image-based alternative):

```bash
podman run --rm -it -v "$PWD":/work:Z -w /work ghcr.io/opentofu/opentofu:1.13.12 init
```

The full walkthrough with real output is in [Hello, OpenTofu](../02-installation.md#hello-opentofu).

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
