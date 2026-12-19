output "file_paths" {
  description = "Map of file key to the path of the created file (as passed in output_dir)"
  value       = { for k, v in local_file.files : k => v.filename }
}

output "file_count" {
  description = "Number of files created by this module"
  value       = length(local_file.files)
}
