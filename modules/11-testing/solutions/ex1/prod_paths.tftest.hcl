# ============================================================
# Exercise 1 solution — run against modules/11-testing/examples:
#   cd modules/11-testing/examples
#   tofu test -test-directory=../solutions/ex1
# ============================================================

variables {
  project_name = "ex1-solution"
  output_dir   = "/tmp/tofu-module11-ex1"
}

run "prod_paths_are_namespaced" {
  command = apply

  variables {
    environment = "prod"
    file_count  = 3
  }

  assert {
    condition     = output.environment == "prod"
    error_message = "output.environment should be prod"
  }

  assert {
    condition = alltrue([
      for p in values(output.service_paths) : strcontains(p, "/prod/")
    ])
    error_message = "every service path must live under <output_dir>/prod/"
  }

  assert {
    condition     = keys(output.service_paths) == ["svc-01", "svc-02", "svc-03"]
    error_message = "expected svc-01..svc-03"
  }
}
