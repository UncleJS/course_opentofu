output "environment" {
  description = "Environment of this state."
  value       = var.environment
}

output "config_paths" {
  description = "Service name => rendered config path."
  value       = { for name, svc in module.svc : name => svc.config_path }
}

# TODO (Milestone 2): endpoints, service_ids and deployment_ids maps.
# TODO (Milestone 3): inventory_path, debug_dump_path (try(..., null)).
