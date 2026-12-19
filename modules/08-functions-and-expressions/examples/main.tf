# Module 08 — Functions & Expressions: worked example
#
# Run `tofu init && tofu apply`, then open `tofu console` in this directory and
# explore the locals below (for example: local.image_parts, local.subnets,
# local.services_by_protocol). Every local is deterministic, so the plan stays
# empty on the second run.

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
    # archive is offline-only (it zips local content). It is used here because
    # its archive_file data source has a repeatable nested block ("source"),
    # which is what a `dynamic` block needs.
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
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
    web = {
      name        = "web-server"
      port        = 8080
      protocol    = "http"
      environment = "dev"
      tags        = { team = "frontend", timeout = "10s" }
    }
    api = {
      name        = "api-server"
      port        = 3000
      protocol    = "https"
      environment = "dev"
      tags        = { team = "backend" }
    }
    cache = {
      name        = "cache"
      port        = 6379
      protocol    = "tcp"
      environment = "dev"
      tags        = { team = "platform" }
    }
  }
}

variable "network_cidr" {
  type    = string
  default = "10.20.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.network_cidr))
    error_message = "network_cidr must be a valid IPv4 CIDR block, e.g. 10.20.0.0/16."
  }
}

variable "release_time" {
  description = "A fixed RFC 3339 timestamp, so the date functions give a stable result."
  type        = string
  default     = "2026-12-19T09:30:00Z"
}

locals {
  # ── for expressions ────────────────────────────────────────────────────────
  all_ports = [for k, svc in var.services : svc.port]

  service_addresses = {
    for k, svc in var.services :
    k => "${svc.protocol}://localhost:${svc.port}"
  }

  service_names = sort([for k, svc in var.services : svc.name])

  # Grouping mode: the `...` collects every value that shares a key into a list
  services_by_protocol = { for k, svc in var.services : svc.protocol => k... }

  # ── regex with named capture groups returns an object ─────────────────────
  image_ref   = "ghcr.io/opentofu/opentofu:1.13.12"
  image_parts = regex("^(?P<registry>[^/]+)/(?P<repository>[^:]+):(?P<tag>.+)$", local.image_ref)

  # ── try() / can() ──────────────────────────────────────────────────────────
  # try() falls back when the "timeout" tag is missing
  timeouts = { for k, svc in var.services : k => try(svc.tags["timeout"], "30s") }

  # can() turns "would this error?" into a bool
  dns_safe_names = { for k, svc in var.services : k => can(regex("^[a-z][a-z0-9-]*$", svc.name)) }

  # ── date and time (pure functions of a fixed input) ───────────────────────
  release_day    = formatdate("YYYY-MM-DD", var.release_time)
  support_ends   = formatdate("YYYY-MM-DD hh:mm:ss", timeadd(var.release_time, "720h"))
  release_before = timecmp(var.release_time, "2027-01-01T00:00:00Z") < 0

  # ── IP networking ──────────────────────────────────────────────────────────
  # One /24 per service, numbered in sorted key order so the result is stable
  subnets = {
    for i, k in sort(keys(var.services)) : k => cidrsubnet(var.network_cidr, 8, i)
  }
  gateways = { for k, cidr in local.subnets : k => cidrhost(cidr, 1) }
}

# ── templatefile(): Ansible-style inventory ─────────────────────────────────
resource "local_file" "inventory" {
  filename = "${path.module}/output/inventory.ini"
  content = templatefile("${path.module}/templates/inventory.tpl", {
    services = var.services
  })
}

# ── yamlencode(): a Compose file (usable with `podman compose`) ─────────────
# The top-level `version:` key is obsolete in the Compose specification, so it
# is not written.
resource "local_file" "compose" {
  filename = "${path.module}/output/compose.yaml"
  content = yamlencode({
    services = {
      for k, svc in var.services : k => {
        image       = "${svc.name}:latest"
        ports       = ["${svc.port}:${svc.port}"]
        environment = [for envk, envv in svc.tags : "${envk}=${envv}"]
        labels      = svc.tags
      }
    }
  })
}

# ── templatefile(): human-readable summary ──────────────────────────────────
resource "local_file" "summary" {
  filename = "${path.module}/output/summary.txt"
  content = templatefile("${path.module}/templates/summary.tpl", {
    services          = var.services
    service_addresses = local.service_addresses
    all_ports         = local.all_ports
    service_names     = local.service_names
  })
}

# ── jsonencode(): network plan built from the cidr* functions ───────────────
resource "local_file" "network_plan" {
  filename = "${path.module}/output/network-plan.json"
  content = jsonencode({
    network  = var.network_cidr
    subnets  = local.subnets
    gateways = local.gateways
    released = local.release_day
  })
}

# ── dynamic block: one nested "source" block per service ─────────────────────
data "archive_file" "service_bundle" {
  type        = "zip"
  output_path = "${path.module}/output/service-bundle.zip"

  dynamic "source" {
    for_each = var.services
    iterator = svc # the default iterator name would be "source"
    content {
      filename = "${svc.key}.env"
      content  = "NAME=${svc.value.name}\nPORT=${svc.value.port}\nSUBNET=${local.subnets[svc.key]}\n"
    }
  }
}

output "service_addresses" {
  value = local.service_addresses
}

output "services_by_protocol" {
  value = local.services_by_protocol
}

output "image_parts" {
  value = local.image_parts
}

output "subnets" {
  value = local.subnets
}

output "bundle_sha256" {
  description = "Changes only when the content of the dynamic source blocks changes."
  value       = data.archive_file.service_bundle.output_sha256
}

output "generated_files" {
  value = [
    local_file.inventory.filename,
    local_file.compose.filename,
    local_file.summary.filename,
    local_file.network_plan.filename,
    data.archive_file.service_bundle.output_path,
  ]
}
