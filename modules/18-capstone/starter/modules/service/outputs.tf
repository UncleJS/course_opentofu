output "config_path" {
  description = "Path of the rendered service.conf."
  value       = local_file.config.filename
}

# TODO (Milestone 2): service_id, endpoint, deployment_id and summary
# (id, port, replicas, image_tag, public, endpoint) for the inventory.
