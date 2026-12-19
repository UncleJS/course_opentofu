# Course checker input: the dev environment plus a CLEARLY FAKE demo
# passphrase. Never put a real passphrase in a file; use
# TF_VAR_state_passphrase from your secret store instead.
state_passphrase = "course-demo-passphrase-NOT-A-SECRET"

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
