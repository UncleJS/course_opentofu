# Layer 2: wraps file-set (layer 1) and adds a manifest.

module "files" {
  source = "../../../ex1/modules/file-set"

  output_dir = var.output_dir
  files      = var.files
}

# timestamp() changes on every run. Store it once in terraform_data and
# ignore later changes, so the manifest does not show a diff on every plan.
resource "terraform_data" "created_at" {
  input = timestamp()

  lifecycle {
    ignore_changes = [input]
  }
}

resource "local_file" "manifest" {
  filename = "${var.output_dir}/${var.manifest_filename}"
  content = jsonencode({
    environment = var.name
    created_at  = terraform_data.created_at.output
    files       = module.files.file_paths
  })
}
