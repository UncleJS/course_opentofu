# Module 09 — encrypting state and plan files with a passphrase (OpenTofu 1.7+).

variable "passphrase" {
  type        = string
  sensitive   = true
  description = "State encryption passphrase (16+ characters). Supply it via TF_VAR_passphrase."
}

resource "terraform_data" "secret_holder" {
  # Pretend this is something sensitive. State stores it; encryption protects it.
  input = {
    db_user = "app"
    note    = "anything in state is readable by whoever can read the state file"
  }
}

output "secret_holder" {
  value = terraform_data.secret_holder.output
}
