language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  # Added in step 3 of the exercise. Before it, there was no backend block,
  # which means the implicit local backend writing ./terraform.tfstate.
  backend "local" {
    path = "state/inventory.tfstate"
  }

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}
