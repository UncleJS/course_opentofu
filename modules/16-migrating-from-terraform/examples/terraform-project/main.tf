# Stable names for an imaginary application. Generated once and kept in state.
resource "random_pet" "app" {
  length = 2
  prefix = var.project
}

resource "random_id" "suffix" {
  byte_length = 4

  keepers = {
    project = var.project
  }
}

# The Terraform-1.5 way to hang a provisioner or a "replace when X changes"
# trigger on nothing in particular. Exercise 2 refactors it to terraform_data.
resource "null_resource" "release" {
  triggers = {
    app_name = random_pet.app.id
    version  = var.release_version
  }
}
