# Module 08 — Exercise 3 solution: a transformation pipeline.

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
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
    }
  }
}

variable "app_topology" {
  type = map(object({
    services = map(object({
      port     = number
      replicas = optional(number, 1)
      env_vars = optional(map(string), {})
    }))
    networks = optional(list(string), [])
  }))

  default = {
    shop = {
      services = {
        web = { port = 8080, replicas = 2, env_vars = { LOG_LEVEL = "info" } }
        api = { port = 9000 }
      }
      networks = ["frontend", "backend"]
    }
    billing = {
      services = {
        worker = { port = 7000, replicas = 3 }
      }
      networks = ["backend", "payments"]
    }
  }

  validation {
    condition = alltrue(flatten([
      for app in values(var.app_topology) : [
        for svc in values(app.services) : svc.port >= 1 && svc.port <= 65535
      ]
    ]))
    error_message = "Every service port must be between 1 and 65535."
  }
}

locals {
  # 1. Flat list of every service instance (app + service + replica index)
  instances = flatten([
    for app_name, app in var.app_topology : [
      for svc_name, svc in app.services : [
        for i in range(svc.replicas) : {
          id       = "${app_name}-${svc_name}-${i}"
          app      = app_name
          service  = svc_name
          replica  = i
          port     = svc.port + i
          env_vars = svc.env_vars
        }
      ]
    ]
  ])

  # 2. "app/service" => list of ports, one per replica
  ports_by_service = merge([
    for app_name, app in var.app_topology : {
      for svc_name, svc in app.services :
      "${app_name}/${svc_name}" => [for i in range(svc.replicas) : svc.port + i]
    }
  ]...)

  # 3. Sorted, deduplicated network names
  networks = sort(distinct(flatten([for app in values(var.app_topology) : app.networks])))
}

# One .env file per service instance, generated with a dynamic block
data "archive_file" "instances" {
  type        = "zip"
  output_path = "${path.module}/output/instances.zip"

  dynamic "source" {
    for_each = { for inst in local.instances : inst.id => inst }
    content {
      filename = "${source.key}.env"
      content = join("", [
        for k, v in merge(source.value.env_vars, { PORT = tostring(source.value.port) }) : "${k}=${v}\n"
      ])
    }
  }
}

resource "local_file" "instances_json" {
  filename = "${path.module}/output/instances.json"
  content  = jsonencode(local.instances)
}

resource "local_file" "ports_json" {
  filename = "${path.module}/output/ports.json"
  content  = jsonencode(local.ports_by_service)
}

resource "local_file" "networks_json" {
  filename = "${path.module}/output/networks.json"
  content  = jsonencode(local.networks)
}

resource "local_file" "summary" {
  filename = "${path.module}/output/summary.txt"
  content  = <<-EOT
    Instances : ${length(local.instances)}
    Services  : ${join(", ", keys(local.ports_by_service))}
    Networks  : ${join(", ", local.networks)}
    Bundle    : ${data.archive_file.instances.output_path} (sha256 ${data.archive_file.instances.output_sha256})
  EOT
}

output "instance_ids" {
  value = [for inst in local.instances : inst.id]
}

output "ports_by_service" {
  value = local.ports_by_service
}

output "networks" {
  value = local.networks
}
