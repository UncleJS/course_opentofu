# Module 03 — Providers & Resources: worked example
#
# Files in this directory:
#   versions.tf        required_providers, a default, an aliased and a for_each provider
#   main.tf            for_each with random_pet + local_file + templatefile (this file)
#   meta.tf            count, lifecycle, provider meta-argument
#   terraform_data.tf  terraform_data with triggers_replace, input/output and a provisioner
#   random.tf          random_password, random_uuid, random_shuffle
#   data.tf            a data source read at apply time, provider-defined functions

# Generate a random pet name per environment
resource "random_pet" "env_name" {
  for_each  = var.environments
  length    = 2
  separator = "-"
  prefix    = each.key

  keepers = {
    environment = each.key
  }
}

# Create one config file per environment. local_file creates the parent
# directory itself, so no separate "mkdir" step is needed.
resource "local_file" "env_config" {
  for_each = var.environments

  filename = "${var.output_dir}/${each.key}-config.txt"
  content  = <<-EOT
    Environment : ${each.key}
    Description : ${each.value}
    Codename    : ${random_pet.env_name[each.key].id}
  EOT

  file_permission = "0644"
}

# Create a master index file listing all environments. The references to
# random_pet.env_name and local_file.env_config inside templatefile() are
# implicit dependencies, so no depends_on is needed.
resource "local_file" "index" {
  filename = "${var.output_dir}/index.txt"

  content = templatefile("${path.module}/templates/index.tpl", {
    environments = var.environments
    pet_names    = { for k, v in random_pet.env_name : k => v.id }
    files        = { for k, v in local_file.env_config : k => v.filename }
  })

  file_permission = "0644"
}
