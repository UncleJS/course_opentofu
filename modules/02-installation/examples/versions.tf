# OpenTofu version constraint. Since OpenTofu 1.12, a `required_version` inside a
# `terraform` block in a .tf file is ignored (it is assumed to be meant for
# Terraform), so the OpenTofu constraint goes in a `language` block instead.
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
