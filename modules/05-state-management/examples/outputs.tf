output "project_id" {
  description = "Stable hex ID derived from project name + environment. Persists in state across applies."
  value       = random_id.project.hex
}

output "output_directory" {
  description = "Absolute path of the environment-specific output directory."
  value       = abspath("${var.output_dir}/${var.environment}")
}

output "config_file_paths" {
  description = "Map of config name to file path for every generated config file."
  value       = { for k, v in local_file.config : k => v.filename }
}

output "manifest_path" {
  description = "Path of the generated manifest.json file."
  value       = local_file.manifest.filename
}

# ── State-exploration hints ───────────────────────────────────────────────────
output "state_commands" {
  description = <<-EOT
    Useful commands to explore and manipulate state for this configuration:

      tofu state list
      tofu state list local_file.config
      tofu state show random_id.project
      tofu state show 'local_file.config["config-01"]'
      tofu state pull | jq '.resources[].type'
      tofu show
      tofu plan -target='local_file.config["config-01"]'
      tofu plan -exclude=terraform_data.checkpoint
      tofu apply -replace=terraform_data.checkpoint
      tofu plan -refresh-only
      tofu state rm local_file.manifest
  EOT
  value       = "See this output's description in outputs.tf; run the commands in the examples/ directory."
}
