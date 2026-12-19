variable "environments" {
  type = map(string)
  default = {
    dev     = "Development — fast iteration"
    staging = "Staging — mirrors production"
    prod    = "Production — stable"
  }
}

resource "random_pet" "name" {
  for_each = var.environments
  prefix   = each.key
}

resource "local_file" "config" {
  for_each = var.environments

  filename        = "${path.module}/output/${each.key}-config.txt"
  content         = "env=${each.key}\ndescription=${each.value}\nname=${random_pet.name[each.key].id}\n"
  file_permission = "0644"
}

output "config_paths" {
  value = { for env, f in local_file.config : env => f.filename }
}

output "pet_names" {
  value = { for env, p in random_pet.name : env => p.id }
}
