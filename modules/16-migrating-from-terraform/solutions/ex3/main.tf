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

# Replaces null_resource.release. terraform_data is built in, so no provider
# is needed, and triggers_replace accepts any value type.
resource "terraform_data" "release" {
  triggers_replace = {
    app_name = random_pet.app.id
    version  = var.release_version
  }
}

# Cross-type move (OpenTofu 1.10+): the existing object is adopted, nothing is
# destroyed or created. Terraform 1.5.7 rejects this block ("Resource type
# mismatch"), so after this apply there is no easy way back to that version.
moved {
  from = null_resource.release
  to   = terraform_data.release
}
