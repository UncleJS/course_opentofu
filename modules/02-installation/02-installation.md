# Module 02 — Installation & Setup

<!-- SPDX-License-Identifier: AGPL-3.0-or-later -->

[![Module](https://img.shields.io/badge/Module-02-blue)](.)
[![Difficulty](https://img.shields.io/badge/Difficulty-Beginner-green)](.)
[![Time](https://img.shields.io/badge/Time-45%20min-lightgrey)](.)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../LICENSE)

---

## Table of Contents

- [Overview](#overview)
  - [Learning objectives](#learning-objectives)
  - [Prerequisites](#prerequisites)
- [Binary Installation Methods](#binary-installation-methods)
  - [Package Managers](#package-managers)
  - [Version Managers](#version-managers)
  - [Manual Installation (any platform)](#manual-installation-any-platform)
  - [Container Image](#container-image)
- [Version Pinning and Upgrade Strategy](#version-pinning-and-upgrade-strategy)
  - [Declaring the OpenTofu Version](#declaring-the-opentofu-version)
  - [Version Constraint Operators](#version-constraint-operators)
  - [`.opentofu-version` File (tofuenv)](#opentofu-version-file-tofuenv)
  - [Upgrade Strategy](#upgrade-strategy)
- [Shell Completions and Editor Setup](#shell-completions-and-editor-setup)
  - [Shell Completions](#shell-completions)
  - [VS Code](#vs-code)
  - [Vim / Neovim](#vim--neovim)
  - [`.editorconfig`](#editorconfig)
- [Initialising a Project](#initialising-a-project)
  - [What `tofu init` Does](#what-tofu-init-does)
  - [`.terraform/` Directory Contents](#terraform-directory-contents)
  - [`.terraform.lock.hcl` — The Lock File](#terraformlockhcl--the-lock-file)
  - [Lock Files Across Platforms](#lock-files-across-platforms)
  - [Provider Plugin Cache](#provider-plugin-cache)
- [CLI Configuration File](#cli-configuration-file)
- [Environment Variables Reference](#environment-variables-reference)
  - [Core Variables](#core-variables)
  - [CLI Argument Injection](#cli-argument-injection)
  - [Log Levels](#log-levels)
  - [There Is No `TOFU_` Alias for `TF_` Variables](#there-is-no-tofu_-alias-for-tf_-variables)
- [Hello, OpenTofu](#hello-opentofu)
- [Exercises](#exercises)
  - [Exercise 1 — Easy: Install and Verify](#exercise-1--easy-install-and-verify)
  - [Exercise 2 — Medium: tofuenv Multi-Version Setup](#exercise-2--medium-tofuenv-multi-version-setup)
  - [Exercise 3 — Hard: Provider Cache Benchmark](#exercise-3--hard-provider-cache-benchmark)
  - [Exercise 4 — Medium: A Lock File for Every Platform](#exercise-4--medium-a-lock-file-for-every-platform)
- [Knowledge Check](#knowledge-check)
- [Further Reading](#further-reading)
- [Summary](#summary)
- [Next Module →](#next-module-)

---

## Overview

Before writing any OpenTofu configuration, your environment needs to be set up correctly. A well-configured environment prevents a whole category of issues: version mismatches between team members, provider plugin re-downloads on every run, and editor errors from missing language support.

This course targets **OpenTofu 1.13** (the examples were run with 1.13.12). Commands shown here work the same on 1.12.x unless a section says otherwise.

### Learning objectives

By the end of this module you will be able to:

- Install OpenTofu with a package manager, a version manager, a verified manual download, or a container image
- Declare which OpenTofu versions a configuration supports, and know why `required_version` in a `.tf` file is no longer enough
- Set up shell completion and an editor with the OpenTofu language server
- Explain what `tofu init` creates, and keep `.terraform.lock.hcl` valid for every platform your team uses
- Configure a shared provider plugin cache and the CLI configuration file
- Use the documented `TF_*` environment variables to control OpenTofu in CI/CD
- Run a complete init → plan → apply → output → destroy cycle on a small configuration

### Prerequisites

- [Module 01 — Introduction](../01-introduction/01-introduction.md)
- A terminal on Linux, macOS or Windows, and permission to install software for your user
- Optional: rootless [Podman](https://podman.io/) if you prefer to run OpenTofu in a container

[↑ Back to TOC](#table-of-contents)

---

## Binary Installation Methods

### Package Managers

The fastest way to install OpenTofu on most systems.

**macOS (Homebrew)**
```bash
brew install opentofu
tofu version
```

**Debian / Ubuntu (apt)** and **RHEL / Fedora / Amazon Linux (dnf/yum)**

The official installer script adds the OpenTofu package repository and its signing key. Download it and read it before running it, rather than piping it straight into a shell:

```bash
curl --proto '=https' --tlsv1.2 -fsSL https://get.opentofu.org/install-opentofu.sh -o install-opentofu.sh
less install-opentofu.sh            # inspect what it will do
chmod +x install-opentofu.sh

./install-opentofu.sh --install-method deb   # Debian / Ubuntu
./install-opentofu.sh --install-method rpm   # RHEL / Fedora / Amazon Linux

tofu version
```

**Windows (winget)**
```powershell
winget install --exact --id=OpenTofu.Tofu
```

**Windows (Chocolatey)**
```powershell
choco install opentofu
```

> **Note:** Package manager versions may lag slightly behind the latest release. For teams that need exact version control, use a version manager.

### Version Managers

Version managers let you install multiple OpenTofu versions and switch between them — essential for teams working across projects with different version constraints.

**tofuenv** (OpenTofu-specific)

```bash
# Install tofuenv
git clone --depth=1 https://github.com/tofuutils/tofuenv.git ~/.tofuenv
echo 'export PATH="$HOME/.tofuenv/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc

# Install specific versions
tofuenv install 1.13.12
tofuenv install 1.12.14

# Install the latest release
tofuenv install latest

# Use a specific version by default
tofuenv use 1.13.12

# Pin a version for a specific directory
echo "1.12.14" > .opentofu-version
# tofuenv auto-selects this version when you're in this directory

# List installed versions
tofuenv list

# List available versions
tofuenv list-remote
```

**asdf** (polyglot version manager, asdf 0.16 or later)

asdf 0.16 replaced `asdf global` and `asdf local` with a single `asdf set` command:

```bash
# Install the OpenTofu plugin for asdf
asdf plugin add opentofu https://github.com/virtualroot/asdf-opentofu.git

# Install a version
asdf install opentofu 1.13.12

# Pin for the current directory (writes ./.tool-versions)
asdf set opentofu 1.13.12

# Set your user-wide default (writes ~/.tool-versions)
asdf set -u opentofu 1.13.12
```

### Manual Installation (any platform)

Every release on GitHub ships the archives plus one checksum file for the whole release, `tofu_<version>_SHA256SUMS`, signed three ways: `.sig` + `.pem` (cosign, keyless) and `.gpgsig` (GPG). There is **no** per-archive `.sha256sum` file. Each archive also has its own `.sig`, `.pem` and `.gpgsig`.

```bash
VERSION="1.13.12"
ARCH="linux_amd64"   # or linux_arm64, darwin_arm64, darwin_amd64, windows_amd64, ...
BASE="https://github.com/opentofu/opentofu/releases/download/v${VERSION}"

curl -fsSLO "${BASE}/tofu_${VERSION}_${ARCH}.zip"
curl -fsSLO "${BASE}/tofu_${VERSION}_SHA256SUMS"
curl -fsSLO "${BASE}/tofu_${VERSION}_SHA256SUMS.sig"
curl -fsSLO "${BASE}/tofu_${VERSION}_SHA256SUMS.pem"
```

**1. Check that the checksum file was signed by the OpenTofu release workflow** (with [cosign](https://docs.sigstore.dev/cosign/system_config/installation/)). The identity ends in the `major.minor` release branch, here `v1.13`:

```bash
cosign verify-blob \
  --certificate-identity "https://github.com/opentofu/opentofu/.github/workflows/release.yml@refs/heads/v1.13" \
  --certificate-oidc-issuer "https://token.actions.githubusercontent.com" \
  --signature "tofu_${VERSION}_SHA256SUMS.sig" \
  --certificate "tofu_${VERSION}_SHA256SUMS.pem" \
  "tofu_${VERSION}_SHA256SUMS"
```

GPG alternative: import the OpenTofu signing key from `https://get.opentofu.org/opentofu.asc`, download `tofu_${VERSION}_SHA256SUMS.gpgsig`, then run `gpg --verify "tofu_${VERSION}_SHA256SUMS.gpgsig" "tofu_${VERSION}_SHA256SUMS"`.

**2. Check the archive against the signed checksum file**, then install it for your user (no `sudo` needed):

```bash
sha256sum --ignore-missing -c "tofu_${VERSION}_SHA256SUMS"
# tofu_1.13.12_linux_amd64.zip: OK
# (macOS: shasum -a 256 --ignore-missing -c ...)

unzip "tofu_${VERSION}_${ARCH}.zip" tofu
mkdir -p ~/.local/bin && mv tofu ~/.local/bin/   # make sure ~/.local/bin is on your PATH
tofu version
```

> **Why both steps?** The checksum only proves the archive matches the file you downloaded next to it. The signature proves that checksum file came from OpenTofu's release pipeline.

### Container Image

The official image is `ghcr.io/opentofu/opentofu`. Its entrypoint is already `tofu`, so you pass only the subcommand:

```bash
podman run --rm ghcr.io/opentofu/opentofu:1.13.12 version
```

```
OpenTofu v1.13.12
on linux_amd64
```

> **Common mistake:** `podman run ... ghcr.io/opentofu/opentofu:1.13.12 tofu plan` runs `tofu tofu plan`, which fails.

**Building your own image.** Since OpenTofu 1.10 the official image is **not supported as a base image**. Copy the binary out of the `-minimal` image in a multi-stage build instead. Save this as `Containerfile`:

```dockerfile
FROM ghcr.io/opentofu/opentofu:1.13.12-minimal AS tofu

FROM docker.io/library/alpine:3.25
RUN apk add --no-cache git bash
COPY --from=tofu /usr/local/bin/tofu /usr/local/bin/tofu
# Bake your configuration into the image instead of mounting it
COPY . /work
WORKDIR /work
ENTRYPOINT ["tofu"]
```

```bash
podman build -t my-tofu -f Containerfile .
podman run --rm my-tofu version

# Each --rm container starts fresh, so run init and plan in the same container
podman run --rm --entrypoint sh my-tofu -c 'tofu init -input=false && tofu plan'
```

> **Quick local option:** for a short experiment you can mount the current directory instead of building an image: `podman run --rm -it -v "$PWD":/work:Z -w /work ghcr.io/opentofu/opentofu:1.13.12 plan`. Files written by the container (`.terraform/`, state) then land in your project directory. For CI and repeatable runs, prefer an image that copies the configuration in.

[↑ Back to TOC](#table-of-contents)

---

## Version Pinning and Upgrade Strategy

Version mismatches are a common source of team friction. A consistent pinning strategy prevents "works on my machine" problems.

### Declaring the OpenTofu Version

> **Changed in OpenTofu 1.12:** a `required_version` argument inside a `terraform` block in a **`.tf`** file is now **ignored**. OpenTofu assumes it is a *Terraform* version constraint, because modules written for Terraform use it that way. There is no warning: a `.tf` file with `required_version = "< 1.0.0"` initialises happily on 1.13.12.

OpenTofu reads its own version constraint from one of these places:

| Where | Works on | Use when |
|---|---|---|
| `language { compatible_with { opentofu = "..." } }` | 1.12+ | New configurations that only need OpenTofu 1.12 or later |
| `terraform { required_version = "..." }` in a **`.tofu`** file | 1.8+ (`.tofu` files arrived in 1.8) | You must also support OpenTofu 1.8–1.11 |
| `terraform { required_version = "..." }` in a `.tf` file | Ignored since 1.12 | Only as a Terraform constraint |

The course examples use the `language` block in `versions.tf`:

```hcl
# versions.tf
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
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }
}
```

If the running OpenTofu doesn't match, `tofu init` stops. Real output from OpenTofu 1.13.12 with `opentofu = ">= 1.14.0"`:

```
Error: Incompatible module

  on versions.tf line 3, in language:
   3:     opentofu = ">= 1.14.0"

This module is not compatible with OpenTofu v1.13.12.

To proceed, either choose another supported OpenTofu version or update this
version constraint. Version constraints are normally set for good reason, so
updating the constraint may lead to other errors or unexpected behavior.
```

> **Modules shared with Terraform users:** Terraform does not understand the `language` block. Put the OpenTofu constraint in `versions.tofu` and keep a Terraform `required_version` in `versions.tf`. When both `versions.tofu` and `versions.tf` exist, OpenTofu reads only `versions.tofu`, so `versions.tofu` must repeat `required_providers`.

### Version Constraint Operators

The same operators apply to OpenTofu and provider versions:

| Operator | Meaning | Example | Matches |
|---|---|---|---|
| `=` | Exact version | `= 1.13.12` | Only 1.13.12 |
| `!=` | Not this version | `!= 1.13.0` | Anything except 1.13.0 |
| `>` | Greater than | `> 1.12.0` | 1.12.1, 1.13.0, ... |
| `>=` | Greater than or equal | `>= 1.12.0` | 1.12.0, 1.13.0, ... |
| `<` | Less than | `< 2.0.0` | 1.x.x |
| `<=` | Less than or equal | `<= 1.13.12` | Up to 1.13.12 |
| `~>` | Pessimistic, three parts: only the last part may grow | `~> 1.13.0` | >= 1.13.0, < 1.14.0 |
| `~>` | Pessimistic, two parts | `~> 1.13` | >= 1.13.0, < 2.0.0 |

### `.opentofu-version` File (tofuenv)

Create this file in your project root to pin the exact version for all team members using tofuenv:

```
1.13.12
```

tofuenv automatically reads this file when you are in the directory. Commit it to your repository. (asdf users get the same effect from `.tool-versions`.)

### Upgrade Strategy

1. **Patch releases** (`1.13.11` → `1.13.12`): low risk; patch releases contain bug and security fixes. Still skim the changelog.
2. **Minor releases** (`1.12.x` → `1.13.0`): read the changelog's *upgrade notes* and *breaking changes*; test in a non-production workspace first. Example: 1.12 started ignoring `required_version` in `.tf` files, and 1.13 changed the bytes `base64gzip()` produces, which can show a one-off diff.
3. **Major releases** (`1.x` → `2.0`): treat as a full migration; expect breaking changes.

```bash
# Check for newer versions
tofuenv list-remote | head -10

# Upgrade tofuenv itself
git -C ~/.tofuenv pull
```

[↑ Back to TOC](#table-of-contents)

---

## Shell Completions and Editor Setup

### Shell Completions

Enable tab completion for `tofu` subcommands and flags (Bash and Zsh):

```bash
tofu -install-autocomplete
# Adds a line like this to ~/.bashrc and/or ~/.zshrc:
#   complete -o nospace -C /path/to/tofu tofu
exec "$SHELL"    # start a new shell so the change takes effect
```

`tofu -uninstall-autocomplete` removes it again.

### VS Code

Install the official **OpenTofu** extension, `opentofu.vscode-opentofu`. It uses the OpenTofu language server [`tofu-ls`](https://github.com/opentofu/tofu-ls) and understands `.tf`, `.tofu`, `.tfvars`, `.tftest.hcl`/`.tofutest.hcl` and `.tfmock.hcl` files:

```bash
code --install-extension opentofu.vscode-opentofu
```

**Recommended VS Code settings** (`settings.json`):

```json
{
  "[opentofu]": {
    "editor.formatOnSave": true,
    "editor.defaultFormatter": "opentofu.vscode-opentofu"
  },
  "[opentofu-vars]": {
    "editor.formatOnSave": true,
    "editor.defaultFormatter": "opentofu.vscode-opentofu"
  },
  "opentofu.languageServer.enable": true,
  "opentofu.validation.enableEnhancedValidation": true
}
```

The extension provides:
- Syntax highlighting for `.tf`, `.tofu` and test files
- Auto-completion for resource arguments and provider attributes
- Go-to-definition for variables, locals and outputs
- Inline documentation from provider schemas
- Format on save using `tofu fmt`

> **Why not the HashiCorp Terraform extension?** It highlights HCL fine, but it formats with `terraform fmt` and validates against Terraform's language, so it doesn't know `.tofu` files or OpenTofu-only features. Don't run both extensions on the same files.

### Vim / Neovim

**Vim** — syntax highlighting and `:TerraformFmt` from vim-terraform (vim-plug, in `~/.vimrc`):

```vim
Plug 'hashivim/vim-terraform'
let g:terraform_fmt_on_save = 1
let g:terraform_binary_path = 'tofu'
```

**Neovim 0.11+** — install the [`tofu-ls`](https://github.com/opentofu/tofu-ls/releases) binary and the `nvim-lspconfig` plugin, then enable the server in `init.lua`:

```lua
vim.lsp.enable('tofu_ls')
```

### `.editorconfig`

Add an `.editorconfig` file to your project root to enforce consistent formatting across editors:

```ini
root = true

[*.{tf,tofu,tfvars,hcl}]
indent_style = space
indent_size = 2
end_of_line = lf
charset = utf-8
trim_trailing_whitespace = true
insert_final_newline = true
```

[↑ Back to TOC](#table-of-contents)

---

## Initialising a Project

### What `tofu init` Does

Running `tofu init` in a directory performs several operations:

1. **Reads the configuration** — `.tf` and `.tofu` files, checks the OpenTofu version constraint, and collects required providers and modules
2. **Configures the backend** — sets up state storage (local by default)
3. **Installs module sources** — downloads remote modules to `.terraform/modules/`
4. **Installs provider plugins** — selects versions (from the lock file if present), downloads them from `registry.opentofu.org`, verifies their signatures and checksums, and places them in `.terraform/providers/`
5. **Writes `.terraform.lock.hcl`** — records the selected provider versions and their checksums

```mermaid
flowchart TD
    A[tofu init] --> B[Read .tf / .tofu files]
    B --> C{OpenTofu version<br/>constraint OK?}
    C -- no --> X[Error: Incompatible module]
    C -- yes --> D[Configure backend]
    D --> E[Install modules<br/>.terraform/modules/]
    E --> F{Lock file has<br/>this provider?}
    F -- yes --> G[Reuse locked version]
    F -- no --> H[Pick newest version<br/>matching constraint]
    G --> I{Plugin cache<br/>configured?}
    H --> I
    I -- yes --> J[Link from cache]
    I -- no --> K[Download from registry]
    J --> L[Verify checksums]
    K --> L
    L --> M[Write .terraform.lock.hcl]
```

### `.terraform/` Directory Contents

After `tofu init` in [`examples/`](examples/), OpenTofu 1.13.12 creates (real `find .terraform | sort` output, shown as a tree):

```
.terraform/
└── providers/
    └── registry.opentofu.org/
        └── hashicorp/
            ├── local/
            │   └── 2.9.1/
            │       ├── linux_amd64/          # provider binary + docs
            │       └── linux_amd64.lock      # install lock file
            └── random/
                └── 3.9.1/
                    ├── linux_amd64/
                    └── linux_amd64.lock
```

A `.terraform/modules/` directory only appears once you use modules, and `.terraform/terraform.tfstate` only when you configure a remote backend (it records the backend settings, not your resources).

**Do NOT commit `.terraform/`** — add it to `.gitignore`:
```gitignore
.terraform/
*.tfstate
*.tfstate.backup
*.tfplan
```

### `.terraform.lock.hcl` — The Lock File

The lock file records the exact provider version selected and the checksums that version is allowed to have. Here is the real file `tofu init` wrote for the examples (trimmed):

```hcl
# This file is maintained automatically by "tofu init".
# Manual edits may be lost in future updates.

provider "registry.opentofu.org/hashicorp/local" {
  version     = "2.9.1"
  constraints = "~> 2.5"
  hashes = [
    "h1:0h5XUt+skYQCSCf+BHzPWHwaqVqo0I+6fasc7/9fP2Y=",
    "h1:5Y/Fp+WG8q5OO7fbf832bKjGJtKwrUmo0dK3e87ByVM=",
    # ... 13 more h1: hashes, one per platform package
    "zh:1127941790dbded1031144cd3617ecb44cdac28dbb4fd32b231f9b9f5f3c957c",
    # ... 14 more zh: hashes, one per platform .zip
  ]
}
```

- `h1:` hashes cover the unpacked package contents; `zh:` hashes cover the `.zip` archives the registry serves.
- The `constraints` line is informational; the constraint in your configuration is what counts.

**Always commit `.terraform.lock.hcl`** (but never `.terraform/`). It ensures:
- Every team member and CI job gets the same provider versions
- A changed or tampered provider package fails the checksum check instead of being installed
- Provider upgrades happen deliberately, in a reviewable diff

To move providers to newer versions within your constraints:

```bash
tofu init -upgrade
```

> **Coming from Terraform?** Since 1.10, when a lock file lists a provider under `registry.terraform.io`, `tofu init` tries to select the matching version of the equivalent provider on `registry.opentofu.org` (for the providers the OpenTofu project republishes).

### Lock Files Across Platforms

A lock file is only useful if it holds checksums for **every platform that will run `tofu init`**: laptops on `darwin_arm64`, CI on `linux_amd64`, a colleague on `windows_amd64`. If the hash for a platform is missing, init on that platform fails or has to add entries to the lock file.

**Since OpenTofu 1.12**, the registry serves checksums for all platforms, and `tofu init` records the full set when it writes the lock file. Count them in the example above: 15 `h1:` and 15 `zh:` hashes per provider, although init only downloaded `linux_amd64`. That removes the need for `tofu providers lock` in most cases.

You still need `tofu providers lock` when:
- providers come from a **filesystem or network mirror** instead of the registry
- the lock file was created by an older OpenTofu (before 1.12) and is missing hashes
- you want to *check* that the lock file covers the platforms you care about

```bash
tofu providers lock \
  -platform=linux_amd64 \
  -platform=darwin_arm64 \
  -platform=windows_amd64
```

Real output on a lock file created by 1.13.12 `tofu init` — nothing to add:

```
- Fetching hashicorp/local 2.9.1 for linux_amd64...
- Fetching hashicorp/random 3.9.1 for linux_amd64...
- Retrieved hashicorp/local 2.9.1 for linux_amd64 (signed, key ID 0C0AF313E5FD9F80)
- Retrieved hashicorp/random 3.9.1 for linux_amd64 (signed, key ID 0C0AF313E5FD9F80)
...
- Obtained hashicorp/local checksums for darwin_arm64; All checksums for this platform were already tracked in the lock file
- Obtained hashicorp/local checksums for windows_amd64; All checksums for this platform were already tracked in the lock file

Success! OpenTofu has validated the lock file and found no need for changes.
```

### Provider Plugin Cache

By default, `tofu init` downloads providers into each project's own `.terraform/` directory. With many projects (or many CI jobs on one runner) that is slow and wasteful. A shared plugin cache downloads each provider version once:

```bash
# In your shell profile (or use plugin_cache_dir in the CLI configuration file)
export TF_PLUGIN_CACHE_DIR="$HOME/.cache/opentofu/plugin-cache"
mkdir -p "$TF_PLUGIN_CACHE_DIR"    # OpenTofu expects the directory to exist
```

How it behaves (all checked on 1.13.12):

- On a cache miss, init downloads into the cache, then **links** the project to it: `.terraform/providers/.../linux_amd64` becomes a **symlink** into the cache rather than a copy, where the OS allows it.
- On a cache hit, init prints `Detected previously-installed hashicorp/local v2.9.1 in the shared cache directory` and downloads nothing — **but only if the project's lock file already has that provider's checksum**. A project with no lock file downloads again, to be able to verify what it records.
- Since **1.10** the cache is **safe for concurrent use**, so parallel CI jobs can share it.
- Cached versions are never deleted automatically; prune old ones yourself.

**`plugin_cache_may_break_dependency_lock_file`** (env var `TF_PLUGIN_CACHE_MAY_BREAK_DEPENDENCY_LOCK_FILE=true`) tells OpenTofu to trust whatever is in the cache even when the lock file has no entry for it. The lock file then records only the checksum of the cached package — valid for *your* OS and CPU, but not for colleagues or CI on other platforms. The documentation reserves it for unusual cases; leave it off and commit a complete lock file instead.

[↑ Back to TOC](#table-of-contents)

---

## CLI Configuration File

Per-user settings that apply to every project — the plugin cache, registry credentials, where providers are installed from — live in the CLI configuration file, not in your `.tf` files.

| Platform | Location | Legacy name still read |
|---|---|---|
| Linux, macOS, BSD | `~/.tofurc`, or `$XDG_CONFIG_HOME/opentofu/tofurc` | `~/.terraformrc` |
| Windows | `%APPDATA%\tofu.rc` | `%APPDATA%\terraform.rc` |
| Any | The file named by `TF_CLI_CONFIG_FILE` (a `*.tfrc` file) | — |

Example `~/.tofurc`:

```hcl
# Shared provider cache (the directory must already exist)
plugin_cache_dir = "$HOME/.cache/opentofu/plugin-cache"

# Leave this false (the default) so lock files stay valid on every platform
plugin_cache_may_break_dependency_lock_file = false

# API token for a private registry or a TACOS. Prefer TF_TOKEN_<host> in CI.
credentials "registry.example.com" {
  token = "REPLACE-ME"
}

# Where providers are installed from
provider_installation {
  # Providers from your company namespace come from a local mirror ...
  filesystem_mirror {
    path    = "/srv/opentofu/providers"
    include = ["registry.example.com/*/*"]
  }
  # ... everything else from the upstream registry
  direct {
    exclude = ["registry.example.com/*/*"]
  }
}
```

Other settings you may meet:

| Setting | Purpose |
|---|---|
| `credentials_helper` | Run an external program to fetch registry tokens instead of storing them in the file |
| `oci_credentials` | Credentials for OCI registries used as provider/module sources and mirrors (1.10+) |
| `provider_installation` → `network_mirror` | Install providers from an HTTPS mirror |
| `provider_installation` → `oci_mirror` | Install providers from an OCI registry (1.10+) |
| `provider_installation` → `dev_overrides` | Use a locally built provider binary while developing a provider (skips lock-file checks) |
| `registry_protocols` | Retry count and timeout for registry requests |

> **Secrets:** a token in `~/.tofurc` is a credential. Keep the file readable only by you (`chmod 600 ~/.tofurc`) and never commit it. `TF_TOKEN_<host>` (dots become underscores, e.g. `TF_TOKEN_registry_example_com`) overrides the file and suits CI secrets.

[↑ Back to TOC](#table-of-contents)

---

## Environment Variables Reference

Environment variables let you control OpenTofu without editing files — essential for CI/CD pipelines where interactive input is not possible. This section covers the variables you are most likely to need; see the [environment variables reference](https://opentofu.org/docs/cli/config/environment-variables/) for the complete documentation.

### Core Variables

| Variable | Purpose | Example |
|---|---|---|
| `TF_LOG` | Enable logs on stderr at a level (see below); unset or `off` disables | `TF_LOG=DEBUG` |
| `TF_LOG_CORE` | Log level for OpenTofu itself only | `TF_LOG_CORE=TRACE` |
| `TF_LOG_PROVIDER` | Log level for provider plugins only | `TF_LOG_PROVIDER=INFO` |
| `TF_LOG_PATH` | Append logs to a file instead of stderr | `TF_LOG_PATH=./tofu.log` |
| `TF_INPUT` | `false`/`0` = never prompt for input (same as `-input=false`) | `TF_INPUT=0` |
| `TF_IN_AUTOMATION` | Any non-empty value adjusts output for automation (e.g. drops "run tofu apply next" hints). Cosmetic only. | `TF_IN_AUTOMATION=1` |
| `TF_VAR_name` | Set input variable `name` | `TF_VAR_environment=prod` |
| `TF_CLI_ARGS` / `TF_CLI_ARGS_name` | Extra arguments for every command / for one command | `TF_CLI_ARGS_plan="-compact-warnings"` |
| `TF_DATA_DIR` | Use another directory instead of `.terraform/` | `TF_DATA_DIR=/tmp/tf-data` |
| `TF_WORKSPACE` | Select a workspace without `tofu workspace select` | `TF_WORKSPACE=staging` |
| `TF_CLI_CONFIG_FILE` | Path of the CLI configuration file | `TF_CLI_CONFIG_FILE=ci.tfrc` |
| `TF_PLUGIN_CACHE_DIR` | Shared provider plugin cache directory | `TF_PLUGIN_CACHE_DIR=$HOME/.cache/opentofu/plugin-cache` |
| `TF_PLUGIN_CACHE_MAY_BREAK_DEPENDENCY_LOCK_FILE` | See [Provider Plugin Cache](#provider-plugin-cache) | `...=true` (rarely) |
| `TF_REGISTRY_DISCOVERY_RETRY` | Retries for registry requests (same as `retry_count` in `registry_protocols`) | `TF_REGISTRY_DISCOVERY_RETRY=5` |
| `TF_REGISTRY_CLIENT_TIMEOUT` | Registry request timeout in seconds (same as `request_timeout_seconds` in `registry_protocols`) | `TF_REGISTRY_CLIENT_TIMEOUT=30` |
| `TF_PROVIDER_DOWNLOAD_RETRY` | Retries for provider downloads | `TF_PROVIDER_DOWNLOAD_RETRY=5` |
| `TF_STATE_PERSIST_INTERVAL` | How often (seconds) state is saved to the backend during long applies (default 20) | `TF_STATE_PERSIST_INTERVAL=30` |
| `TF_IGNORE` | `trace` = log which files `.terraformignore` excludes | `TF_IGNORE=trace` |
| `TF_ENCRYPTION` | HCL or JSON that overrides the `terraform { encryption {} }` block (module 09) | `TF_ENCRYPTION='key_provider ...'` |
| `TF_TOKEN_<host>` | API token for a registry host (dots → `_`) | `TF_TOKEN_registry_example_com=...` |
| `OPENTOFU_ENFORCE_GPG_VALIDATION` | `true` = refuse providers whose GPG signature can't be verified | `OPENTOFU_ENFORCE_GPG_VALIDATION=true` |
| `TOFU_CPU_PROFILE` | Write a Go pprof CPU profile to this file (debugging OpenTofu itself; not covered by compatibility promises) | `TOFU_CPU_PROFILE=cpu.prof` |

### CLI Argument Injection

`TF_CLI_ARGS` adds arguments to every command; `TF_CLI_ARGS_<command>` adds them to one command only:

```bash
# Always run plan with -compact-warnings
export TF_CLI_ARGS_plan="-compact-warnings"

# Never prompt in CI (or set TF_INPUT=0)
export TF_CLI_ARGS_plan="-input=false"

# Always inject backend config for init
export TF_CLI_ARGS_init="-backend-config=backend.hcl"
```

> Be careful with `TF_CLI_ARGS_apply="-auto-approve"`: it removes the confirmation prompt from every apply in that shell.

### Log Levels

| Level | What is logged |
|---|---|
| `TRACE` | Everything — gRPC calls, internal operations (very verbose) |
| `DEBUG` | High-detail operational logs |
| `INFO` | Normal operational messages |
| `WARN` | Non-fatal issues |
| `ERROR` | Errors only |
| `JSON` | `TRACE`-level logs encoded as JSON, for tooling |

Logging is off when `TF_LOG` is unset or set to `off`.

```bash
# Debug a specific apply, writing logs to file
TF_LOG=DEBUG TF_LOG_PATH=./tofu-debug.log tofu apply
```

> Debug and trace logs can contain secrets (provider credentials, variable values). Don't attach them to public issues unredacted.

### There Is No `TOFU_` Alias for `TF_` Variables

OpenTofu keeps Terraform's `TF_` names for compatibility. There is **no** general `TOFU_`-prefixed alias: `TOFU_LOG=DEBUG` or `TOFU_DATA_DIR=...` does nothing. Only the variables documented with an OpenTofu-specific name (such as `TOFU_CPU_PROFILE` and `OPENTOFU_ENFORCE_GPG_VALIDATION`) use another prefix.

[↑ Back to TOC](#table-of-contents)

---

## Hello, OpenTofu

Time to run everything end to end. The configuration in [`examples/`](examples/) has three files:

**`versions.tf`** — the OpenTofu and provider constraints from [Declaring the OpenTofu Version](#declaring-the-opentofu-version).

**`main.tf`**
```hcl
# A random two-word name, so every learner gets a different greeting.
resource "random_pet" "name" {
  length = 2
}

# Write the greeting to a local file. local_file creates missing parent directories.
resource "local_file" "hello" {
  filename        = "${var.output_dir}/hello.txt"
  content         = "Hello, OpenTofu! Greetings from ${random_pet.name.id}.\n"
  file_permission = "0644"
}
```

**`outputs.tf`** (and `variables.tf`, which declares `output_dir`, default `"output"`)
```hcl
output "greeting" {
  description = "The text written to the file."
  value       = trimspace(local_file.hello.content)
}

output "file_path" {
  description = "Absolute path of the generated file."
  value       = abspath(local_file.hello.filename)
}
```

The output below is real, from OpenTofu 1.13.12 in a container working in `/w/hello`. Your pet name and paths will differ.

**1. `tofu init`** — installs the providers and writes the lock file:

```
Initializing the backend...

Initializing provider plugins...
- Finding hashicorp/random versions matching "~> 3.7"...
- Finding hashicorp/local versions matching "~> 2.5"...
- Installing hashicorp/random v3.9.1...
- Installing hashicorp/local v2.9.1...
- Installed hashicorp/random v3.9.1 (signed, key ID 0C0AF313E5FD9F80)
- Installed hashicorp/local v2.9.1 (signed, key ID 0C0AF313E5FD9F80)

Providers are signed by their developers.
If you'd like to know more about provider signing, you can read about it here:
https://opentofu.org/docs/cli/plugins/signing/

OpenTofu has created a lock file .terraform.lock.hcl to record the provider
selections it made above. Include this file in your version control repository
so that OpenTofu can guarantee to make the same selections by default when
you run "tofu init" in the future.

OpenTofu has been successfully initialized!
```

The directory now contains `.terraform/` (the providers, see [`.terraform/` Directory Contents](#terraform-directory-contents)) and `.terraform.lock.hcl`.

**2. `tofu plan`** — shows what would happen, changes nothing:

```
OpenTofu used the selected providers to generate the following execution
plan. Resource actions are indicated with the following symbols:
  + create

OpenTofu will perform the following actions:

  # local_file.hello will be created
  + resource "local_file" "hello" {
      + content              = (known after apply)
      + content_base64sha256 = (known after apply)
      + content_base64sha512 = (known after apply)
      + content_md5          = (known after apply)
      + content_sha1         = (known after apply)
      + content_sha256       = (known after apply)
      + content_sha512       = (known after apply)
      + directory_permission = "0777"
      + file_permission      = "0644"
      + filename             = "output/hello.txt"
      + id                   = (known after apply)
    }

  # random_pet.name will be created
  + resource "random_pet" "name" {
      + id        = (known after apply)
      + length    = 2
      + separator = "-"
    }

Plan: 2 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  + file_path = "/w/hello/output/hello.txt"
  + greeting  = (known after apply)
```

`content` is `(known after apply)` because it depends on the random name, which doesn't exist yet.

**3. `tofu apply`** — shows the same plan, asks `Enter a value:` (type `yes`), then creates the resources in dependency order:

```
random_pet.name: Creating...
random_pet.name: Creation complete after 0s [id=whole-collie]
local_file.hello: Creating...
local_file.hello: Creation complete after 0s [id=db6638368046b650ebc31aea81a3abb939f58383]

Apply complete! Resources: 2 added, 0 changed, 0 destroyed.

Outputs:

file_path = "/w/hello/output/hello.txt"
greeting = "Hello, OpenTofu! Greetings from whole-collie."
```

A `terraform.tfstate` file now records both resources (module 05 covers state).

**4. `tofu output`** — reads outputs from state at any time:

```bash
$ tofu output
file_path = "/w/hello/output/hello.txt"
greeting = "Hello, OpenTofu! Greetings from whole-collie."
$ cat output/hello.txt
Hello, OpenTofu! Greetings from whole-collie.
```

**5. `tofu destroy`** — removes everything this configuration created (after a `yes`):

```
local_file.hello: Destroying... [id=db6638368046b650ebc31aea81a3abb939f58383]
local_file.hello: Destruction complete after 0s
random_pet.name: Destroying... [id=whole-collie]
random_pet.name: Destruction complete after 0s

Destroy complete! Resources: 2 destroyed.
```

Destroy runs in reverse dependency order: the file first, then the name it depends on.

[↑ Back to TOC](#table-of-contents)

---

## Exercises

Solutions are in [`solutions/`](solutions/).

### Exercise 1 — Easy: Install and Verify

1. Install OpenTofu using the method appropriate for your OS (or use the container image)
2. Run `tofu version` and record the output
3. Run `tofu -help` and identify 5 subcommands you have not yet used
4. Enable shell completions and verify they work by pressing Tab after typing `tofu `
5. Run the [Hello, OpenTofu](#hello-opentofu) walkthrough in `examples/` and check you get the same plan

Expected output of `tofu version` (your version and platform may differ):
```
OpenTofu v1.13.12
on linux_amd64
```

---

### Exercise 2 — Medium: tofuenv Multi-Version Setup

1. Install `tofuenv` using the instructions in this module
2. Install **two different versions** of OpenTofu: `1.12.14` and `1.13.12`
3. Create a directory `~/tofu-test/` and add a `.opentofu-version` file pinning version `1.12.14`
4. Navigate into the directory and run `tofu version` — confirm it shows 1.12.14
5. From outside the directory, run `tofu version` — confirm it shows your default version
6. Add a `versions.tf` that requires OpenTofu `>= 1.13.0` using a `language` block, and run `tofu init` in the `1.12.14`-pinned directory — observe the error
7. Replace the `language` block with `terraform { required_version = ">= 1.13.0" }` in the same `versions.tf` and run `tofu init` again. What happens, and why?
8. Explain in writing: why does OpenTofu enforce a version constraint, and what could happen without it?

---

### Exercise 3 — Hard: Provider Cache Benchmark

1. Create three empty project directories: `project-a/`, `project-b/` and `project-c/`
2. In each, create a `versions.tf` that requires the `local` and `random` providers
3. **Without** a plugin cache: run `time tofu init` in `project-a`
4. Configure a plugin cache, either with `TF_PLUGIN_CACHE_DIR` or with `plugin_cache_dir` in a CLI configuration file (`TF_CLI_CONFIG_FILE` lets you test one without touching `~/.tofurc`). Create the directory first.
5. Move `project-a/.terraform/` aside and run `tofu init` again in `project-a` (it has a lock file now)
6. Copy `project-a/.terraform.lock.hcl` into `project-b`, then run `time tofu init` in `project-b` and in `project-c` (which has no lock file). Compare the messages: which project downloaded again, and why?
7. Inspect the cache directory and `project-b/.terraform/providers/` with `ls -l` — is the provider copied or linked?
8. Write a short analysis: when is the plugin cache most valuable (team size, CI/CD frequency, network bandwidth), and why is `plugin_cache_may_break_dependency_lock_file = true` a bad trade?

---

### Exercise 4 — Medium: A Lock File for Every Platform

1. In a copy of `examples/`, delete any `.terraform.lock.hcl` and run `tofu init`
2. Count the `h1:` and `zh:` hashes per provider in the new lock file. Which platform did init actually download?
3. Run `tofu providers lock -platform=linux_amd64 -platform=darwin_arm64 -platform=windows_amd64`. Did the lock file change? (`git diff` or `diff` against a saved copy)
4. Explain when you still need `tofu providers lock` with OpenTofu 1.12 and later
5. Decide which files from this directory belong in git and write the `.gitignore` lines for the rest

[↑ Back to TOC](#table-of-contents)

---

## Knowledge Check

1. Your `versions.tf` contains `terraform { required_version = ">= 1.14.0" }` and you run OpenTofu 1.13.12. What happens, and why?
   <details><summary>Answer</summary>

   `tofu init` succeeds. Since OpenTofu 1.12, `required_version` in a `terraform` block inside a `.tf` file is ignored, because OpenTofu assumes it is a Terraform constraint. Use a `language { compatible_with { opentofu = ">= 1.14.0" } }` block (1.12+) or put `required_version` in a `.tofu` file.
   </details>

2. You downloaded `tofu_1.13.12_linux_amd64.zip`. Which files do you need to verify it, and in what order?
   <details><summary>Answer</summary>

   `tofu_1.13.12_SHA256SUMS` plus its signature: `.sig` and `.pem` for cosign (or `.gpgsig` for GPG). First verify the signature of the SHA256SUMS file (cosign `verify-blob` with the release workflow identity for `v1.13`), then check the archive against it with `sha256sum --ignore-missing -c tofu_1.13.12_SHA256SUMS`. There is no per-archive `.sha256sum` file.
   </details>

3. Why does `podman run --rm ghcr.io/opentofu/opentofu:1.13.12 tofu plan` fail, and how do you build your own image with OpenTofu in it?
   <details><summary>Answer</summary>

   The image's entrypoint is already `tofu`, so this runs `tofu tofu plan`. Pass only the subcommand (`... :1.13.12 plan`). For a custom image, the official image is not supported as a base image since 1.10: use a multi-stage `Containerfile` with `FROM ghcr.io/opentofu/opentofu:1.13.12-minimal AS tofu` and `COPY --from=tofu /usr/local/bin/tofu /usr/local/bin/tofu` into your own base image.
   </details>

4. Which files and directories does `tofu init` create in a fresh project with two providers, and which of them do you commit?
   <details><summary>Answer</summary>

   `.terraform/` (provider binaries under `.terraform/providers/`, and `.terraform/modules/` if you use modules) and `.terraform.lock.hcl`. Commit `.terraform.lock.hcl`; never commit `.terraform/`.
   </details>

5. Your team uses macOS laptops and Linux CI. With OpenTofu 1.13, do you need `tofu providers lock`?
   <details><summary>Answer</summary>

   Usually not. Since 1.12, `tofu init` records checksums for all platforms when it installs providers from the registry. You still need `tofu providers lock -platform=...` when providers come from a filesystem/network mirror, or when an older lock file is missing hashes.
   </details>

6. With a plugin cache configured, project B still downloads providers that are already in the cache. What is the most likely reason, and what is the wrong fix?
   <details><summary>Answer</summary>

   Project B has no lock file (or no entry for that provider), so OpenTofu can't verify the cached package against a recorded checksum and downloads it again. The right fix is to commit a lock file. The wrong fix is `plugin_cache_may_break_dependency_lock_file = true`, which records only the checksum of your local platform's package and breaks the lock file for other platforms.
   </details>

7. A CI job sets `TOFU_LOG=DEBUG` but sees no logs. Why?
   <details><summary>Answer</summary>

   There is no `TOFU_` alias for the `TF_` variables. Use `TF_LOG=DEBUG` (optionally with `TF_LOG_PATH`).
   </details>

8. Where does OpenTofu look for the CLI configuration file on Linux and on Windows, and how do you point it at a different file?
   <details><summary>Answer</summary>

   Linux/macOS: `~/.tofurc` or `$XDG_CONFIG_HOME/opentofu/tofurc` (legacy `~/.terraformrc`). Windows: `%APPDATA%\tofu.rc` (legacy `terraform.rc`). Set `TF_CLI_CONFIG_FILE` to use another file.
   </details>

[↑ Back to TOC](#table-of-contents)

---

## Further Reading

- [OpenTofu Installation Docs](https://opentofu.org/docs/intro/install/) — Official install guide for all platforms
- [Verifying and installing standalone binaries](https://opentofu.org/docs/intro/install/standalone/) — cosign verification details
- [OpenTofu container image](https://opentofu.org/docs/intro/install/docker/) — Running and building with the official image
- [tofuenv GitHub](https://github.com/tofuutils/tofuenv) — Version manager for OpenTofu
- [asdf-opentofu Plugin](https://github.com/virtualroot/asdf-opentofu) — asdf integration for OpenTofu
- [OpenTofu VS Code extension](https://marketplace.visualstudio.com/items?itemName=OpenTofu.vscode-opentofu) and [tofu-ls](https://github.com/opentofu/tofu-ls) — Editor support
- [Version constraints and the `language` block](https://opentofu.org/docs/language/settings/) — `compatible_with`, `.tofu` vs `.tf`
- [CLI configuration file](https://opentofu.org/docs/cli/config/config-file/) — `.tofurc`, plugin cache, provider installation, credentials
- [OpenTofu Environment Variables](https://opentofu.org/docs/cli/config/environment-variables/) — Full reference
- [Dependency lock file](https://opentofu.org/docs/language/files/dependency-lock/) — Lock file deep-dive
- [`tofu providers lock`](https://opentofu.org/docs/cli/commands/providers/lock/) — Adding checksums for other platforms

[↑ Back to TOC](#table-of-contents)

---

## Summary

| Concept | Key Takeaway |
|---|---|
| Installation | Package manager for simplicity; tofuenv/asdf for team version consistency; verify manual downloads with the signed `SHA256SUMS` |
| Container | `podman run ghcr.io/opentofu/opentofu:<ver> <subcommand>`; build your own image from `-minimal` with `COPY --from` |
| Version constraint | Since 1.12 use `language { compatible_with { opentofu = ... } }` (or `required_version` in a `.tofu` file); `required_version` in `.tf` is ignored |
| Lock file | Commit `.terraform.lock.hcl`; since 1.12 `tofu init` records all platforms; never commit `.terraform/` |
| Plugin cache | `TF_PLUGIN_CACHE_DIR` / `plugin_cache_dir`; links instead of copying; safe for concurrent use since 1.10; keep `plugin_cache_may_break_dependency_lock_file` off |
| CLI config | `~/.tofurc` / `%APPDATA%\tofu.rc` or `TF_CLI_CONFIG_FILE`: cache, credentials, provider installation |
| Editor | Official OpenTofu VS Code extension (`opentofu.vscode-opentofu`) or `tofu-ls` in Neovim |
| `TF_LOG` | Set to `DEBUG` or `TRACE` when diagnosing problems; there are no `TOFU_` aliases |

[↑ Back to TOC](#table-of-contents)

---

## Next Module →

**[Module 03 — Providers & Resources](../03-providers-and-resources/03-providers-and-resources.md)**

Learn how providers work, explore the `local` and `random` providers in depth, and master every resource meta-argument.

[↑ Back to TOC](#table-of-contents)

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
