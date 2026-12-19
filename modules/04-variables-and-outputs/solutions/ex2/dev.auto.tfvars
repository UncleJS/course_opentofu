app = {
  name        = "shop-api"
  environment = "staging"
  replicas    = 2
  feature_flags = {
    new_checkout = true
    dark_mode    = false
  }
}
