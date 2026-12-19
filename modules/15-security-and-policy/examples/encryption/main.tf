# ============================================================
# Module 15 — state and plan encryption (OpenTofu 1.7+)
#
# random_password.db is "sensitive": hidden in plan output, but stored in
# plaintext in the state file — unless the state is encrypted.
# encryption.tf encrypts both the state and saved plan files.
# ============================================================

resource "random_password" "db" {
  length  = 24
  special = false
}

resource "local_file" "app_config" {
  filename        = "${path.module}/out/app.conf"
  file_permission = "0640"
  content         = "db_user = app\n# the password is NOT written here; it lives only in state\n"
}
