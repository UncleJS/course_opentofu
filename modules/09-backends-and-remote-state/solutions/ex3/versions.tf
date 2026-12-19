language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  # Exercise 3, final step: encryption is enforced. The "unencrypted" method
  # and the fallback used during the migration have been removed.
  encryption {
    key_provider "pbkdf2" "main" {
      passphrase = var.passphrase
    }

    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }

    state {
      method   = method.aes_gcm.main
      enforced = true
    }

    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
  }

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }
}
