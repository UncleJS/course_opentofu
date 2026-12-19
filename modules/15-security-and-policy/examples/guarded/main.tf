# ============================================================
# Module 15 — a small configuration for the Conftest policies in ../policy
#
#   ../run-policy.sh                                   -> passes
#   ../run-policy.sh -- -var file_permission=0666      -> world-writable denied
#   ../run-policy.sh -- -var 'labels={owner="me"}'     -> missing env label
#   apply, then ../run-policy.sh -- -var enable_report=false -> deletion denied
# ============================================================

module "app" {
  source = "./modules/app"
  name   = "billing"
  labels = var.labels
}

resource "local_file" "config" {
  filename        = "${path.module}/out/app.conf"
  file_permission = var.file_permission
  content         = "app = ${module.app.name}\n"
}

resource "local_file" "report" {
  filename        = "${path.module}/out/report.txt"
  file_permission = "0644"
  content         = "labels: ${jsonencode(var.labels)}\n"

  lifecycle {
    enabled = var.enable_report
  }
}
