output "service_id" {
  description = "Stable random id of the service."
  value       = random_id.service.hex
}

output "config_path" {
  description = "Path of the rendered service.conf."
  value       = local_file.config.filename
}

output "endpoint" {
  description = "Internal URL of the service."
  value       = "http://${var.name}.${var.environment}.internal:${var.spec.port}"
}

output "deployment_id" {
  description = "Id of the current deployment marker; changes on every replacement."
  value       = terraform_data.deployment.id
}

output "summary" {
  description = "Everything the fleet inventory needs about this service."
  value = {
    id        = random_id.service.hex
    port      = var.spec.port
    replicas  = var.spec.replicas
    image_tag = var.spec.image_tag
    public    = var.spec.public
    endpoint  = "http://${var.name}.${var.environment}.internal:${var.spec.port}"
  }
}
