# Production: pinned images, at least 2 replicas, quiet logs.
environment = "prod"
release     = "2026.12.1"

labels = {
  owner       = "platform-team"
  cost_center = "cc-2002"
}

services = {
  api = {
    port      = 8080
    replicas  = 3
    image_tag = "1.3.2"
    log_level = "warn"
  }
  web = {
    port      = 8081
    replicas  = 3
    public    = true
    image_tag = "2.0.1"
    log_level = "warn"
  }
  worker = {
    port      = 8082
    replicas  = 2
    image_tag = "1.1.0"
    log_level = "warn"
  }
}
