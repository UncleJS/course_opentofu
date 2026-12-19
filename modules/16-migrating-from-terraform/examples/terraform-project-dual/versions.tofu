# Dual-tool repository: this file is read by OpenTofu only, and it hides
# versions.tf from OpenTofu. It must therefore repeat required_providers.
#
# OpenTofu 1.12+ reads its version constraint from the language block.
# To also support OpenTofu 1.8-1.11, use
#   terraform { required_version = ">= 1.8.0" }
# here instead: inside a .tofu file, required_version is an OpenTofu
# constraint.
language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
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
