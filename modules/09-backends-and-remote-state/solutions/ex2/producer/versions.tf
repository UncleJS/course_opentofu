language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  # Exercise 2: the producer's state now lives on the demo http server.
  # Password: export TF_HTTP_PASSWORD=...
  backend "http" {
    address        = "http://127.0.0.1:8080/state/producer"
    lock_address   = "http://127.0.0.1:8080/state/producer"
    unlock_address = "http://127.0.0.1:8080/state/producer"
    username       = "tofu"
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
