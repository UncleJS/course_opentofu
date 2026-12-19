# Module 17 — lifecycle { destroy = false } and dynamic prevent_destroy (1.12+)
#
# No .course-check-apply marker here on purpose: `tofu destroy` only forgets
# local_file.audit_log and then exits with status 1, which is the documented
# behaviour (add -suppress-forget-errors to exit 0).

variable "protect_database" {
  description = "Dynamic prevent_destroy (1.12+): true blocks any plan that destroys the database."
  type        = bool
  default     = false
}

resource "local_file" "audit_log" {
  filename        = "${path.module}/output/audit.log"
  content         = "created by OpenTofu; kept on destroy\n"
  file_permission = "0644"

  lifecycle {
    destroy = false # destroy and removal only forget it; the file stays
  }
}

resource "terraform_data" "database" {
  input = "orders-db"

  lifecycle {
    prevent_destroy = var.protect_database
  }
}
