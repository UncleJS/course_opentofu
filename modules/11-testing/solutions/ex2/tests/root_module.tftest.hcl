# ============================================================
# Integration tests: this root module + module 06 file-generator
# ============================================================

variables {
  output_dir = "/tmp/tofu-module11-ex2-root"
}

# 1. Plan succeeds with defaults
run "plan_succeeds_with_defaults" {
  command = plan

  assert {
    condition     = length(module.notes.file_paths) == 2
    error_message = "the plan should contain 2 files"
  }
}

# 2. Apply creates files and the outputs match
run "apply_creates_files" {
  command = apply

  assert {
    condition     = output.total_files_created == 2
    error_message = "expected 2 files, got ${output.total_files_created}"
  }

  assert {
    condition     = output.file_paths["readme"] == "/tmp/tofu-module11-ex2-root/dev-readme.txt"
    error_message = "file names must be <output_dir>/<environment>-<key>.txt"
  }
}

# 3. A bad value is rejected by the root module's validation
run "rejects_unknown_environment" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}
