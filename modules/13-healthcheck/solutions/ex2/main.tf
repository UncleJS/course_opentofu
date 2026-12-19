# Exercise 2 — the FIXED version.
#
# The smelly version had:
#
#   variable "db_password" {
#     type    = string
#     default = "SuperSecret123"   # <- committed to git, visible to everyone
#   }
#
# The fix: no literal default, and `sensitive = true` so OpenTofu redacts the
# value in plan/apply output. Supply the real value at run time, e.g.
#   export TF_VAR_db_password='...'   (from your secret manager)
# Remember: the value is still stored in plain text in state unless you
# enable state encryption (Module 09 / Module 15).

variable "db_password" {
  description = "Database password. Supply it via TF_VAR_db_password; never commit it."
  type        = string
  sensitive   = true
  default     = null
}

variable "output_dir" {
  description = "Directory for the generated files."
  type        = string
  default     = "/tmp/tofu-healthcheck-ex2"
}

# Only write the credentials file when a password was supplied.
resource "local_sensitive_file" "db_config" {
  count = var.db_password == null ? 0 : 1

  filename        = "${var.output_dir}/db.conf"
  file_permission = "0600"
  content         = "user=app\npassword=${var.db_password}\n"
}

resource "local_file" "readme" {
  filename = "${var.output_dir}/README.txt"
  content  = "db.conf is written only when TF_VAR_db_password is set.\n"
}

output "db_config_written" {
  description = "Whether db.conf was written (true only when a password was supplied)."
  value       = length(local_sensitive_file.db_config) > 0
}
