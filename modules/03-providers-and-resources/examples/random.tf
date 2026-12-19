# random_password: like random_string, but `result` is marked sensitive and the
# provider also exposes a bcrypt_hash. Use it for anything secret.
resource "random_password" "app" {
  length           = 24
  special          = true
  override_special = "!#%*-_"

  keepers = {
    # Rotate the password by bumping build_version.
    build = var.build_version
  }
}

# A random UUID, e.g. for a deployment ID.
resource "random_uuid" "deployment" {}

# Pick two of the environments in a random (but stable) order.
resource "random_shuffle" "canary_order" {
  input        = keys(var.environments)
  result_count = 2
}

resource "local_sensitive_file" "app_credentials" {
  filename        = "${var.output_dir}/app-credentials.txt"
  content         = "password=${random_password.app.result}\n"
  file_permission = "0600"
}
