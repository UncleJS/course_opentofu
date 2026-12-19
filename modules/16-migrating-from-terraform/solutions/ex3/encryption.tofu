# State encryption: the point of no return for Terraform.
#
# Once OpenTofu writes encrypted state, Terraform cannot read it at all
# (the state file has no "version" attribute). Going back requires
# OpenTofu itself to decrypt the state first (swap method and fallback below).
#
# The file uses the .tofu extension so that Terraform would never see the
# encryption block even if someone ran it against this directory.

variable "state_passphrase" {
  description = "Passphrase for state encryption (at least 16 characters)."
  type        = string
  sensitive   = true
}

terraform {
  encryption {
    key_provider "pbkdf2" "lab" {
      passphrase = var.state_passphrase
    }

    method "aes_gcm" "lab" {
      keys = key_provider.pbkdf2.lab
    }

    # Reads the existing plaintext state once. Remove this method and the
    # fallback after the first encrypted apply, then add `enforced = true`.
    method "unencrypted" "migrate" {}

    state {
      method = method.aes_gcm.lab

      fallback {
        method = method.unencrypted.migrate
      }
    }
  }
}
