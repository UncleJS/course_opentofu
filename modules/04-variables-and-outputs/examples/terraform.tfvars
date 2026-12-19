# terraform.tfvars is loaded automatically.
app = {
  name        = "my-app"
  environment = "dev"
  replicas    = 1
  feature_flags = {
    dark_mode = true
  }
}

tags = {
  team = "platform"
}
