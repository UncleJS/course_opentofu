# Module 09 — Exercise 3 solution: a secret kept in encrypted state.

variable "passphrase" {
  type        = string
  sensitive   = true
  description = "State encryption passphrase (16+ characters). Use TF_VAR_passphrase."
}

# random_password's result is stored in state in clear text, unless the
# state is encrypted. This is the reason to encrypt.
resource "random_password" "db" {
  length  = 24
  special = false
}

output "db_password_length" {
  # The length is not secret, so it is safe to un-mark it.
  value = nonsensitive(length(random_password.db.result))
}
