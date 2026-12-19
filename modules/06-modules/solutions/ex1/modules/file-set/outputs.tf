output "file_paths" {
  description = "Map of file key to the absolute path of the file"
  value       = { for k, f in local_file.this : k => abspath(f.filename) }
}
