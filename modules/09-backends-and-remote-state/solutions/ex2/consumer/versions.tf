language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  backend "local" {
    path = "terraform.tfstate"
  }

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}
