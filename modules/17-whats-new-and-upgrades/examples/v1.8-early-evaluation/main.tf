# Module 17 — early evaluation (OpenTofu 1.8+)
#
# Three places that used to need literal values take variables here:
#   versions.tf  backend "local" { path = ... } and the encryption block
#   main.tf      module "greeting" { source = ... }

module "greeting" {
  source = "./modules/greeting-${var.module_variant}"

  environment = var.environment
  output_dir  = "${path.root}/output"
}
