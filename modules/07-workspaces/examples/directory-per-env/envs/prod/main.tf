# Directory-per-environment: this directory is the prod root module, with its own state.
# Prod can differ in shape (extra file) and protection without any workspace logic.

module "app" {
  source = "../../modules/app"

  environment = "prod"
  replicas    = 5
  output_dir  = "${path.root}/output"
  protect     = true
  files = {
    config  = "prod config — hardened"
    runbook = "prod on-call runbook"
  }
}

output "file_paths" {
  value = module.app.file_paths
}
