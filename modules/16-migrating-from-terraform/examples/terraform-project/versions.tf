# A typical Terraform 1.5-era configuration, kept exactly as a Terraform user
# would have written it. The lab migrates it to OpenTofu without editing it.
#
# `required_version` here is a *Terraform* constraint. Terraform enforces it.
# OpenTofu 1.12+ ignores `required_version` in .tf files (it assumes the value
# is meant for Terraform); see ../terraform-project-dual for how to give
# OpenTofu its own constraint in a .tofu file.
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}
