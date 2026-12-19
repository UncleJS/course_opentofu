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
    # Built-in provider: needed only to call provider::terraform::* functions.
    terraform = {
      source = "terraform.io/builtin/terraform"
    }
  }
}

# The local provider takes no configuration arguments. The empty block is
# optional; it is shown here so the aliased configurations below have a
# default sibling.
provider "local" {}

# A second, aliased configuration of the same provider. Resources opt in with
# `provider = local.mirror`.
provider "local" {
  alias = "mirror"
}

# Provider for_each (OpenTofu 1.9+): one provider configuration per key.
# The keys must be known before planning, so they come from a variable or a
# local, never from a resource attribute.
provider "local" {
  alias    = "per_env"
  for_each = var.environments
}
