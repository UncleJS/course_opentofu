# ============================================================
# Module 18 — capstone solution: platform config fleet.
#
#   env/<env>.tfvars --> module.service[<name>] --> service.conf
#                    \-> local_file.fleet_inventory (YAML)
#
# State: state/<env>.tfstate (state.tf), encrypted (encryption.tf).
# Refactor history: refactor.tf.
# ============================================================

locals {
  env_dir = "${var.output_root}/${var.environment}"

  # Labels every resource gets; the caller's labels win on conflicts.
  labels = merge(
    { environment = var.environment, managed_by = "opentofu" },
    var.labels,
  )
}

module "service" {
  source   = "./modules/service"
  for_each = var.services

  name        = each.key
  environment = var.environment
  release     = var.release
  spec        = each.value
  output_dir  = local.env_dir
  labels      = local.labels
}

resource "local_file" "fleet_inventory" {
  filename             = "${local.env_dir}/inventory.yaml"
  file_permission      = "0640"
  directory_permission = "0750"
  content = templatefile("${path.module}/templates/inventory.yaml.tftpl", {
    environment = var.environment
    release     = var.release
    services    = { for name, svc in module.service : name => svc.summary }
  })
}

# Zero-or-one resource without count (OpenTofu 1.11+).
resource "local_file" "debug_dump" {
  filename             = "${local.env_dir}/debug.json"
  file_permission      = "0600"
  directory_permission = "0750"
  content              = jsonencode({ services = var.services, labels = local.labels })

  lifecycle {
    enabled = var.debug
  }
}

# Warns, never blocks: a whole non-prod fleet should stay cheap.
check "fleet_capacity" {
  assert {
    condition     = var.environment == "prod" || sum([for s in values(var.services) : s.replicas]) <= 6
    error_message = "The ${var.environment} fleet runs ${sum([for s in values(var.services) : s.replicas])} replicas in total; non-prod budget is 6."
  }
}
