output "project_id" {
  description = "Stable hex project ID."
  value       = random_id.project.hex
}

output "active_services" {
  description = "Map of enabled services with their configuration."
  value       = local.active_services
}

output "disabled_services" {
  description = "List of service names that are disabled."
  value = [
    for name, svc in var.services :
    name if !svc.enabled
  ]
}

output "bundle_path" {
  description = "Path to the zip bundle built with dynamic blocks."
  value       = archive_file.bundle.output_path
}

output "bundle_size" {
  description = "Size of the zip bundle in bytes."
  value       = archive_file.bundle.output_size
}

output "dynamic_config_path" {
  description = "Path to the generated dynamic config file."
  value       = local_file.dynamic_config.filename
}

output "debug_dump_path" {
  description = "Path to the debug dump, or null when var.debug is false."
  # A disabled resource evaluates to null; try() avoids an attribute-of-null error.
  value = try(local_file.debug_dump.filename, null)
}

output "peer_names" {
  description = "One pet name per provider instance."
  value       = { for k, pet in random_pet.peer : k => pet.id }
}
