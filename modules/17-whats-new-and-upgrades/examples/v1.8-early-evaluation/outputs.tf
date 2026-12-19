output "greeting_file" {
  description = "File written by the selected module variant."
  value       = module.greeting.filename
}

output "module_variant" {
  description = "The module variant chosen during init."
  value       = var.module_variant
}
