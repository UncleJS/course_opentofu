language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  # Step 1 of a migration from plain to encrypted state (see README.md):
  # new writes are encrypted, existing unencrypted state can still be read.
  encryption {
    # Must be declared before a fallback can reference it.
    method "unencrypted" "migrate" {}

    key_provider "pbkdf2" "main" {
      passphrase = var.passphrase # at least 16 characters
    }

    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }

    state {
      method = method.aes_gcm.main
      fallback {
        method = method.unencrypted.migrate
      }
      # Step 2, after one apply: delete the fallback and the "unencrypted"
      # method above, then add:  enforced = true
    }

    plan {
      method = method.aes_gcm.main
      fallback {
        method = method.unencrypted.migrate
      }
    }
  }
}
