language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  required_providers {
    # Exact pins make the mirror contents predictable. In a normal project a
    # pessimistic constraint (~> 3.7) plus the committed lock file is enough.
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
    local = {
      source  = "hashicorp/local"
      version = "2.9.1"
    }
  }
}
