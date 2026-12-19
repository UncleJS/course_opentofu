# Module 17 — the enabled meta-argument (OpenTofu 1.11+)
#
# Before 1.11: count = var.write_notes ? 1 : 0 and local_file.notes[0].
# Since 1.11:  lifecycle { enabled = var.write_notes } and local_file.notes.
# A disabled resource is null, so guard references with a conditional.

variable "write_notes" {
  type    = bool
  default = true
}

resource "local_file" "notes" {
  filename        = "${path.module}/output/notes.txt"
  content         = "Release notes for this example\n"
  file_permission = "0644"

  lifecycle {
    enabled = var.write_notes
  }
}

output "notes_file" {
  value = var.write_notes ? local_file.notes.filename : null
}
