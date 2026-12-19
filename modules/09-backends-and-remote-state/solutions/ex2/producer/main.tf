# Module 09 — Exercise 2 solution: the producer, unchanged except for its backend
# (see versions.tf).

variable "environment" {
  type    = string
  default = "dev"
}

resource "random_pet" "app" {
  length = 2
  keepers = {
    environment = var.environment
  }
}

locals {
  settings = {
    environment = var.environment
    log_level   = var.environment == "prod" ? "warn" : "debug"
    port        = 8080
  }
}

resource "local_file" "app_config" {
  filename        = "${path.module}/output/${random_pet.app.id}.json"
  content         = jsonencode(local.settings)
  file_permission = "0644"
}

output "app_name" {
  description = "Generated application name"
  value       = random_pet.app.id
}

output "config_path" {
  description = "Path of the generated config file"
  value       = local_file.app_config.filename
}

output "settings" {
  description = "Settings other configurations may depend on"
  value       = local.settings
}
