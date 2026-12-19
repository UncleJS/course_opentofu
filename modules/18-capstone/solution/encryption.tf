# State and saved plans are encrypted (OpenTofu 1.7+, Modules 09 and 15).
# The passphrase is never in the code: set TF_VAR_state_passphrase, or put
# the whole block in TF_ENCRYPTION.
terraform {
  encryption {
    key_provider "pbkdf2" "main" {
      passphrase = var.state_passphrase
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
}
