# Module 08 — Exercise 2 solution: generate three config files from one variable.

language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "services" {
  type = map(object({
    name        = string
    port        = number
    protocol    = optional(string, "http")
    environment = optional(string, "dev")
    tags        = optional(map(string), {})
  }))
  default = {
    web = { name = "web", port = 8080, tags = { team = "frontend" } }
    api = { name = "api", port = 3000, protocol = "https", environment = "staging", tags = { team = "backend" } }
    db  = { name = "db", port = 5432, protocol = "tcp", environment = "staging" }
  }
}

locals {
  environments = sort(distinct([for s in values(var.services) : s.environment]))

  # environment name => list of service names in that environment
  by_environment = {
    for env in local.environments :
    env => sort([for s in values(var.services) : s.name if s.environment == env])
  }
}

resource "local_file" "inventory" {
  filename = "${path.module}/output/inventory.ini"
  content = templatefile("${path.module}/templates/inventory.ini.tpl", {
    by_environment = local.by_environment
    services       = var.services
  })
}

resource "local_file" "compose" {
  filename = "${path.module}/output/compose.yaml"
  content = yamlencode({
    services = {
      for k, s in var.services : s.name => {
        image  = "localhost/${s.name}:latest"
        ports  = ["${s.port}:${s.port}"]
        labels = merge(s.tags, { environment = s.environment })
      }
    }
  })
}

resource "local_file" "summary" {
  filename = "${path.module}/output/summary.txt"
  content = templatefile("${path.module}/templates/summary.txt.tpl", {
    services = var.services
    ports    = join(", ", sort([for s in values(var.services) : tostring(s.port)]))
  })
}

output "generated_files" {
  value = {
    inventory = local_file.inventory.filename
    compose   = local_file.compose.filename
    summary   = local_file.summary.filename
  }
}
