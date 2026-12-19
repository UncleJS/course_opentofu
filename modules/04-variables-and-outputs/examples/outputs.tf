output "config_path" {
  description = "Absolute path to the generated app configuration file"
  value       = abspath(local_file.app_config.filename)

  # Output preconditions are checked during plan as well as apply, so they
  # must only use values that are known then. (fileexists() on a file that is
  # created by this same run would fail on the very first plan.)
  precondition {
    condition     = endswith(local_file.app_config.filename, ".json")
    error_message = "The app config must be written as a .json file."
  }
}

output "summary_path" {
  description = "Path to the human-readable deployment summary"
  value       = local_file.deployment_summary.filename
}

output "app_summary" {
  description = "Human-readable deployment summary string"
  value       = "App '${var.app.name}' deployed to '${var.app.environment}' with ${local.effective_replicas} replica(s)"
}

output "effective_replicas" {
  description = "Actual replica count after production minimum enforcement"
  value       = local.effective_replicas
}

output "is_production" {
  description = "Whether this is a production deployment"
  value       = local.is_production
}

output "tags" {
  description = "Default tags merged with var.tags"
  value       = local.tags
}

output "db_password" {
  description = "The effective database password. Shown as <sensitive>; read with `tofu output -raw db_password`."
  value       = local.db_password
  sensitive   = true
}
