variable "state_passphrase" {
  description = "Passphrase for the pbkdf2 key provider (at least 16 characters). Supply it with TF_VAR_state_passphrase or a -var-file that is NOT in Git."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.state_passphrase) >= 16
    error_message = "The pbkdf2 key provider needs a passphrase of at least 16 characters."
  }
}
