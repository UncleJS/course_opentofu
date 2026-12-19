# prod.tfvars is NOT loaded automatically. Use: tofu plan -var-file=prod.tfvars
app = {
  name        = "my-app"
  environment = "prod"
  replicas    = 3
  log_level   = "warn"
  feature_flags = {
    dark_mode    = true
    new_checkout = false
  }
}

tags = {
  team        = "platform"
  cost_centre = "engineering"
}
