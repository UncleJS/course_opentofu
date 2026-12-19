language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  # Explicit local backend. Change this block (and run `tofu init -migrate-state`)
  # to move the state somewhere else.
  backend "local" {
    path = "terraform.tfstate"
  }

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
