# Module 17 — deprecated variables and outputs (OpenTofu 1.10+)
#
# The child module deprecates one input and one output. Using either from the
# root module produces a warning with the module author's message.

module "app" {
  source = "./modules/app"

  name       = "billing"
  log_format = "json" # deprecated input: triggers a warning
}

output "app_url" {
  value = module.app.url # deprecated output: triggers a warning
}

output "app_endpoint" {
  value = module.app.endpoint # the replacement: no warning
}
