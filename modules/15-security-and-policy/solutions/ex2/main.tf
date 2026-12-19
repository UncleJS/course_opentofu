# Exercise 2 — a configuration to test the policies in ./policy against.
#   ../../examples/run-policy.sh -C . -p policy                          -> pass
#   ../../examples/run-policy.sh -C . -p policy -- -var password_length=8 -> deny
#   ../../examples/run-policy.sh -C . -p policy -- -var key_file=local    -> deny

variable "password_length" {
  description = "Length of the generated password (policy: at least 16)."
  type        = number
  default     = 24
}

variable "key_file" {
  description = "Which resource type writes key.pem: sensitive (local_sensitive_file) or local (local_file)."
  type        = string
  default     = "sensitive"

  validation {
    condition     = contains(["sensitive", "local"], var.key_file)
    error_message = "key_file must be \"sensitive\" or \"local\"."
  }
}

resource "random_password" "db" {
  length = var.password_length
}

resource "local_sensitive_file" "key" {
  count           = var.key_file == "sensitive" ? 1 : 0
  filename        = "${path.module}/out/key.pem"
  file_permission = "0600"
  content         = "-----BEGIN DEMO KEY-----\nnot-a-real-key\n-----END DEMO KEY-----\n"
}

resource "local_file" "key" {
  count           = var.key_file == "local" ? 1 : 0
  filename        = "${path.module}/out/key.pem"
  file_permission = "0600"
  content         = "-----BEGIN DEMO KEY-----\nnot-a-real-key\n-----END DEMO KEY-----\n"
}
