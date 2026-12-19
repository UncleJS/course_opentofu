# Directory-per-environment: this directory is the dev root module, with its own state.
# A real setup would also have its own backend block here (key = "dev/terraform.tfstate").

module "app" {
  source = "../../modules/app"

  environment = "dev"
  replicas    = 1
  output_dir  = "${path.root}/output"
  files = {
    config = "dev config — debug mode ON"
  }
}

output "file_paths" {
  value = module.app.file_paths
}
