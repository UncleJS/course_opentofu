# Module 17 — the language block (OpenTofu 1.12+)
# Change the constraint in versions.tf to ">= 1.14.0" and run `tofu init` to
# see the "Incompatible module" error shown in the lesson.

resource "local_file" "stamp" {
  filename        = "${path.module}/output/stamp.txt"
  content         = "initialised by a compatible OpenTofu\n"
  file_permission = "0644"
}
