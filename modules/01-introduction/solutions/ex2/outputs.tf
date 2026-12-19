output "app_name" {
  description = "Resource A."
  value       = random_pet.app_name.id
}

output "config_path" {
  description = "Resource B, as an absolute path."
  value       = abspath(local_file.config.filename)
}

output "readme_path" {
  description = "Resource C, as an absolute path."
  value       = abspath(local_file.readme.filename)
}

output "validate_status" {
  description = "Resource D."
  value       = terraform_data.validate.output
}

output "token" {
  description = "Resource E."
  value       = random_string.token.result
}
