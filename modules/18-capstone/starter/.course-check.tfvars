# Course checker input: the dev environment (same values as env/dev.tfvars).
environment = "dev"
release     = "2026.12.1"

labels = {
  owner       = "platform-team"
  cost_center = "cc-1001"
}

services = {
  api = {
    port      = 8080
    log_level = "debug"
    image_tag = "1.4.0-rc.1"
    env_vars  = { FEATURE_FLAGS = "all" }
  }
  web = {
    port   = 8081
    public = true
  }
  worker = {
    port = 8082
  }
}
