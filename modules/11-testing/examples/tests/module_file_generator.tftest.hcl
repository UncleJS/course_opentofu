# ============================================================
# tests/module_file_generator.tftest.hcl
#
# Testing a different module from this test file:
#   run { module { source = "..." } }
# switches the module under test for that run. Relative paths
# resolve from the root module directory (examples/), not from
# tests/. Here we unit-test module 06's file-generator, and a
# small test-only fixture module that reads a file.
# ============================================================

variables {
  output_dir  = "/tmp/tofu-test-module11-filegen"
  environment = "test"
}

# ── Unit test: module 06 file-generator (real apply) ──────────────────────
run "file_generator_creates_files" {
  command = apply

  module {
    source = "../../06-modules/examples/file-generator"
  }

  variables {
    files = {
      alpha = "first file"
      beta  = "second file"
    }
    file_prefix = "unit"
  }

  assert {
    condition     = output.file_count == 2
    error_message = "file-generator should create exactly 2 files"
  }

  assert {
    condition     = output.file_paths["alpha"] == "/tmp/tofu-test-module11-filegen/unit-alpha.txt"
    error_message = "file names must be <output_dir>/<prefix>-<key>.txt"
  }
}

# ── Negative test: the module rejects an empty files map ──────────────────
run "file_generator_rejects_empty_map" {
  command = plan

  module {
    source = "../../06-modules/examples/file-generator"
  }

  variables {
    files = {}
  }

  expect_failures = [var.files]
}

# ── A fixture reads what the module wrote, using run.<name>.<output> ───────
# The fixture lives in tests/fixtures/reader and has a data "local_file".
run "read_back_generated_file" {
  command = apply

  module {
    source = "./tests/fixtures/reader"
  }

  variables {
    path = run.file_generator_creates_files.file_paths["beta"]
  }

  assert {
    condition     = startswith(output.content, "second file")
    error_message = "the generated file should start with its content"
  }

  assert {
    condition     = strcontains(output.content, "environment : test")
    error_message = "the generated file should carry the environment footer"
  }
}
