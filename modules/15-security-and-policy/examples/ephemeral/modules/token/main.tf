variable "prefix" {
  description = "Prefix for the session token."
  type        = string
}

ephemeral "random_password" "session" {
  length  = 16
  special = false
}

# A child-module output that carries an ephemeral value must say so.
output "session" {
  description = "A per-run session token."
  value       = "${var.prefix}-${ephemeral.random_password.session.result}"
  ephemeral   = true
}
