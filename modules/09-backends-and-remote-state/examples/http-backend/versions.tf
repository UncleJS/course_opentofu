language {
  compatible_with {
    opentofu = ">= 1.13.0"
  }
}

terraform {
  # Needs the demo server from ./server running on 127.0.0.1:8080 (see README.md).
  # The password is not here: set TF_HTTP_PASSWORD in the environment.
  backend "http" {
    address        = "http://127.0.0.1:8080/state/module-09"
    lock_address   = "http://127.0.0.1:8080/state/module-09"
    unlock_address = "http://127.0.0.1:8080/state/module-09"
    username       = "tofu"
    # lock_method = "LOCK", unlock_method = "UNLOCK" and update_method = "POST" are the defaults
  }
}
