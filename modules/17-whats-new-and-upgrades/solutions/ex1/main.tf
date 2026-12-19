# Exercise 1 solution: replace the count = cond ? 1 : 0 idiom with
# lifecycle { enabled } (1.11+) and keep the existing object with moved.

variable "write_report" {
  type    = bool
  default = true
}

resource "local_file" "report" {
  filename        = "${path.module}/output/report.txt"
  content         = "weekly report\n"
  file_permission = "0644"

  lifecycle {
    enabled = var.write_report
  }
}

# The old address was local_file.report[0]. Without this block OpenTofu would
# destroy report[0] and create report.
moved {
  from = local_file.report[0]
  to   = local_file.report
}

output "report_file" {
  value = var.write_report ? local_file.report.filename : null
}
