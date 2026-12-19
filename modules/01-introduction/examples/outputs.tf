output "app_name" {
  description = "The generated pet name."
  value       = random_pet.name.id
}

output "suffix" {
  description = "The independent random suffix."
  value       = random_string.suffix.result
}

output "config_path" {
  description = "Absolute path of the generated config file."
  value       = abspath(local_file.config.filename)
}

output "notify_input" {
  description = "What terraform_data.notify received from local_file.config."
  value       = terraform_data.notify.output
}
