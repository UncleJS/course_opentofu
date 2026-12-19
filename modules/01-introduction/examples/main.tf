# A tiny dependency graph (DAG) you can inspect with `tofu graph`.
#
#   random_pet.name ──► local_file.config ──► terraform_data.notify
#   random_string.suffix  (independent: created in parallel with random_pet.name)

# Root node: no dependencies, so it is created in the first wave.
resource "random_pet" "name" {
  length = 2
}

# Independent root node: nothing references it and it references nothing,
# so OpenTofu creates it at the same time as random_pet.name.
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Implicit dependency: the reference to random_pet.name.id creates the edge.
resource "local_file" "config" {
  filename = "${var.output_dir}/app.conf"
  content  = "app_name = ${random_pet.name.id}\n"
}

# Implicit dependency on local_file.config through its attributes.
# terraform_data is built into OpenTofu: no provider to install.
resource "terraform_data" "notify" {
  input = {
    config_file = local_file.config.filename
    checksum    = local_file.config.content_sha256
  }
}
