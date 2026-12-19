output "manifest_path" {
  description = "Absolute path of the environment manifest"
  value       = abspath(local_file.manifest.filename)

  # The filename is known at plan time, so this check runs during plan,
  # before anything is written. (fileexists() would fail on the first plan,
  # because the file is only created during apply.)
  precondition {
    condition     = can(regex("^[a-z0-9-]+\\.json$", basename(local_file.manifest.filename)))
    error_message = "The manifest file name must be lowercase kebab-case and end in .json."
  }
}

output "file_paths" {
  description = "Paths of the files created by the inner file-set module"
  value       = module.files.file_paths
}
