# Exercise 1 — the configuration contains NO encryption block and NO
# passphrase. migrate.sh supplies the whole encryption configuration through
# TF_ENCRYPTION, the way a CI job would from its secret store.

resource "random_password" "api_key" {
  length  = 32
  special = false
}

resource "terraform_data" "service" {
  input = {
    name        = "billing"
    key_version = 1
  }
}

output "api_key_length" {
  description = "Only the length is shown; the key itself is in state."
  value       = nonsensitive(length(random_password.api_key.result))
}
