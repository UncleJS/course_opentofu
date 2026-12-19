# Staging: same shape as prod, smaller.
environment = "staging"
release     = "2026.12.1"

labels = {
  owner       = "platform-team"
  cost_center = "cc-1001"
}

services = {
  api = {
    port      = 8080
    replicas  = 2
    image_tag = "1.3.2"
  }
  web = {
    port      = 8081
    replicas  = 2
    public    = true
    image_tag = "2.0.1"
  }
  worker = {
    port      = 8082
    image_tag = "1.1.0"
  }
}
