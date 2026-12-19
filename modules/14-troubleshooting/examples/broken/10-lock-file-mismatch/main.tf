resource "random_pet" "release" {
  length = 2
}

output "release_name" {
  description = "Generated release name."
  value       = random_pet.release.id
}
