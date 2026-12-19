output "greeting" {
  description = "The text written to the file."
  value       = trimspace(local_file.hello.content)
}

output "file_path" {
  description = "Absolute path of the generated file."
  value       = abspath(local_file.hello.filename)
}
