output "password_length" {
  description = "Length of the generated password. nonsensitive() is safe here: a length reveals nothing useful."
  value       = nonsensitive(length(random_password.db.result))
}
