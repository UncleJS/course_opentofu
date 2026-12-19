language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  required_providers {
    # tls >= 4.1 has the ephemeral tls_private_key and *_wo attributes.
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.1"
    }
    # random >= 3.7 has the ephemeral random_password.
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}
