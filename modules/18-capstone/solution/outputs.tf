output "environment" {
  description = "Environment of this state."
  value       = var.environment
}

output "endpoints" {
  description = "Service name => internal URL."
  value       = { for name, svc in module.service : name => svc.endpoint }
}

output "service_ids" {
  description = "Service name => stable id."
  value       = { for name, svc in module.service : name => svc.service_id }
}

output "deployment_ids" {
  description = "Service name => current deployment marker id."
  value       = { for name, svc in module.service : name => svc.deployment_id }
}

output "inventory_path" {
  description = "Path of the fleet inventory."
  value       = local_file.fleet_inventory.filename

  precondition {
    condition     = length(module.service) == length(var.services)
    error_message = "Every service in var.services must have a module instance."
  }
}

output "debug_dump_path" {
  description = "Path of the debug dump, or null when debug is off."
  value       = try(local_file.debug_dump.filename, null)
}
