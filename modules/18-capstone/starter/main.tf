# ============================================================
# Module 18 — capstone starter: platform config fleet.
#
# This skeleton plans and applies as it is. Work through the
# milestones in 18-capstone.md; each TODO names its milestone.
#
# Keep the addresses module.svc, local_file.inventory and
# local_file.legacy_hosts until Milestone 6: the refactor
# milestone renames them without destroying anything.
# ============================================================

# TODO (Milestone 1): state.tf with a backend "local" whose path is
# state/<environment>.tfstate (early evaluation).

locals {
  env_dir = "output/${var.environment}"

  # TODO (Milestone 2): merged labels: environment + managed_by + var.labels.
}

module "svc" {
  source   = "./modules/service"
  for_each = var.services

  name       = each.key
  output_dir = local.env_dir

  # TODO (Milestone 2): pass environment, release, spec = each.value, labels.
}

# TODO (Milestone 3): render this from templates/inventory.yaml.tftpl into
# inventory.yaml, using every service's summary output.
resource "local_file" "inventory" {
  filename             = "${local.env_dir}/inventory.txt"
  file_permission      = "0640"
  directory_permission = "0750"
  content              = join("", [for name, svc in module.svc : "${name} ${svc.config_path}\n"])
}

# Legacy: an /etc/hosts-style file some old tooling still reads.
# Milestone 6 stops managing it (removed block) without deleting the file.
resource "local_file" "legacy_hosts" {
  filename             = "${local.env_dir}/hosts"
  file_permission      = "0640"
  directory_permission = "0750"
  content              = join("", [for name in sort(keys(var.services)) : "127.0.0.1 ${name}.${var.environment}.internal\n"])
}

# TODO (Milestone 3): local_file.debug_dump, switched on/off with lifecycle.enabled.
# TODO (Milestone 4): check "fleet_capacity" (non-prod: 6 replicas in total, warn only).
