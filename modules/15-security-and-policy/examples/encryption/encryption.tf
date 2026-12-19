# Steady state after the migration in encryption-walkthrough.sh:
# every state and saved plan write is encrypted with AES-GCM, using a key
# derived (PBKDF2) from a passphrase that is never in the code.
terraform {
  encryption {
    key_provider "pbkdf2" "main" {
      # Early evaluation (1.8+): variables and locals may be used here.
      passphrase = var.state_passphrase
    }

    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }

    state {
      method = method.aes_gcm.main
      # Refuse to WRITE unencrypted state, even if someone adds an
      # unencrypted method later. (Reads are governed by method/fallback.)
      enforced = true
    }

    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
  }
}
