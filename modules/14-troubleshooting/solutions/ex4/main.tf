# ── FIXED: variable type is number but default is a string ──────────────────
# Error: Invalid default value for variable  (reported by `tofu init`)
#
# FIX: change default = "three" to default = 3

variable "replica_count" {
  description = "Number of replicas to create."
  type        = number
  # FIXED ↓ — numeric literal
  default = 3
}

resource "local_file" "config" {
  filename        = "/tmp/tofu-broken-04/config.json"
  file_permission = "0644"

  content = jsonencode({
    replicas = var.replica_count
  })
}
