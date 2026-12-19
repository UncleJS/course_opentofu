output "project_id" {
  description = "Stable hex ID derived from project name + environment. Persists in state across applies."
  value       = random_id.project["main"].hex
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
  value       = local_file.summary.filename
}
