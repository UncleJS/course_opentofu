resource "local_file" "this" {
  for_each = var.files

  filename        = "${var.output_dir}/${each.key}.txt"
  content         = each.value
  file_permission = var.file_permission
}
