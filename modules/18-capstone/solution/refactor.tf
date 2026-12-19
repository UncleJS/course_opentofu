# ============================================================
# Milestone 6 — refactor without destroying anything (Modules 05 and 12).
# Keep these blocks until every environment's state has been applied
# with them; then they can be deleted.
# ============================================================

# The module call used to be called "svc".
moved {
  from = module.svc
  to   = module.service
}

# The inventory used to be a plain-text file named "inventory".
moved {
  from = local_file.inventory
  to   = local_file.fleet_inventory
}

# The old hosts file is replaced by the inventory. Stop managing it, but leave
# the file on disk for the legacy tooling that still reads it.
removed {
  from = local_file.legacy_hosts

  lifecycle {
    destroy = false
  }
}
