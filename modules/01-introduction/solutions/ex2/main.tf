# Exercise 2 as real configuration. Run `tofu graph` to check your hand-drawn graph.

# Resource A: no dependencies.
resource "random_pet" "app_name" {
  length = 2
}

# Resource B: implicit dependency on A.
resource "local_file" "config" {
  filename = "${var.output_dir}/config.txt"
  content  = "app_name = ${random_pet.app_name.id}\n"
}

# Resource C: implicit dependency on B.
resource "local_file" "readme" {
  filename = "${var.output_dir}/README.txt"
  content  = "Configuration lives in ${local_file.config.filename}\n"
}

# Resource D: explicit dependencies on B and C.
resource "terraform_data" "validate" {
  input = "validated"

  depends_on = [
    local_file.config,
    local_file.readme,
  ]
}

# Resource E: no dependencies.
resource "random_string" "token" {
  length  = 16
  special = false
}
