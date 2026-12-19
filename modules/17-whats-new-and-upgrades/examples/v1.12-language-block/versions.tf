# The language block (OpenTofu 1.12+) holds the OpenTofu version constraint.
# Since 1.12 OpenTofu ignores required_version in a .tf file (it is treated as
# a Terraform constraint), so the language block is where the check happens.
language {
  compatible_with {
    opentofu = ">= 1.13.0, < 2.0.0"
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
