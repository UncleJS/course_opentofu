# Module 07 — Exercise 1 solution

[![Module](https://img.shields.io/badge/module-07%20of%2018-blue?style=flat-square)](../../07-workspaces.md)
[![License: AGPL v3](https://img.shields.io/badge/License-AGPL_v3-blue.svg)](../../../../LICENSE)

This exercise is a CLI walkthrough on the module's [`examples/`](../../examples/) configuration. The outputs below are real (OpenTofu 1.13, local backend).

```bash
cd modules/07-workspaces/examples
tofu init

tofu workspace new dev
tofu apply -var-file=envs/dev.tfvars

tofu workspace new staging
tofu apply -var-file=envs/staging.tfvars

tofu workspace new prod
tofu apply -var-file=envs/prod.tfvars
```

`tofu workspace list` marks the current workspace with `*`:

```
  default
  dev
* prod
  staging
```

Each non-default workspace has its own state file:

```
terraform.tfstate.d/dev/terraform.tfstate
terraform.tfstate.d/prod/terraform.tfstate
terraform.tfstate.d/staging/terraform.tfstate
```

`tofu state list` differs per workspace: dev tracks `config` and `notes`, prod also tracks `runbook`. You can read another workspace without switching by setting `TF_WORKSPACE` for one command:

```bash
TF_WORKSPACE=dev tofu state list
# local_file.workspace_files["config"]
# local_file.workspace_files["notes"]
```

Clean up (prod is protected by `prevent_destroy`, so override it explicitly):

```bash
tofu workspace select prod    && tofu destroy -var protect=false
tofu workspace select staging && tofu destroy -var-file=envs/staging.tfvars
tofu workspace select dev     && tofu destroy -var-file=envs/dev.tfvars
tofu workspace select default
tofu workspace delete dev && tofu workspace delete staging && tofu workspace delete prod
```

---

© 2026 UncleJS — Licensed under [AGPL-3.0-or-later](https://www.gnu.org/licenses/agpl-3.0.txt)
