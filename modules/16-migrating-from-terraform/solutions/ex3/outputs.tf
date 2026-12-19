output "app_name" {
  description = "Generated application name."
  value       = random_pet.app.id
}

output "bucket_name" {
  description = "Name built from the pet name and the random suffix."
  value       = "${random_pet.app.id}-${random_id.suffix.hex}"
}

output "release_id" {
  description = "ID of the release marker resource."
  value       = terraform_data.release.id
}
