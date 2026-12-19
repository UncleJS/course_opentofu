# Dual-tool repository: this file is read by Terraform only.
#
# When versions.tofu exists next to it, OpenTofu ignores versions.tf entirely
# (a .tofu file hides the .tf file with the same base name, OpenTofu 1.8+).
# Terraform never reads .tofu files, so each tool gets its own constraint.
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
