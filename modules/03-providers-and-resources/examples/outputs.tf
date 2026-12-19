output "env_config_paths" {
  description = "Map of environment name to config file path"
  value       = { for k, v in local_file.env_config : k => v.filename }
}

output "env_codenames" {
  description = "Map of environment name to generated codename"
  value       = { for k, v in random_pet.env_name : k => v.id }
}

output "index_path" {
  description = "Path to the master index file (made absolute with abspath())"
  value       = abspath(local_file.index.filename)
}

output "index_line_count" {
  description = "Number of lines in the index file, read back through a data source"
  value       = length(split("\n", data.local_file.index_readback.content))
}

output "note_paths" {
  description = "Paths of the count-based note files (splat expression)"
  value       = local_file.note[*].filename
}

output "build" {
  description = "The terraform_data output attribute mirrors its input"
  value       = terraform_data.build.output
}

output "deployment_id" {
  description = "Random UUID for this deployment"
  value       = random_uuid.deployment.result
}

output "canary_order" {
  description = "Randomly shuffled environments to roll out first"
  value       = random_shuffle.canary_order.result
}

output "app_password" {
  description = "Generated password. Redacted in the CLI; read it with `tofu output -raw app_password`."
  value       = random_password.app.result
  sensitive   = true
}

output "templates_dir_exists" {
  description = "Result of the provider-defined function provider::local::direxists()"
  value       = local.templates_dir_exists
}
