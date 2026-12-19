# ============================================================
# Unit tests: module 06 file-generator on its own.
# Relative module sources resolve from the root module
# directory (solutions/ex2), not from tests/.
# ============================================================

mock_provider "local" {} # unit tests: nothing is written to disk

variables {
  output_dir = "/tmp/tofu-module11-ex2-unit"
  files = {
    a = "aaa"
    b = "bbb"
    c = "ccc"
  }
}

run "counts_and_names" {
  command = apply # mocked apply: computed values are known, no files written

  module {
    source = "../../../06-modules/examples/file-generator"
  }

  variables {
    file_prefix = "unit"
  }

  assert {
    condition     = output.file_count == 3
    error_message = "expected 3 files"
  }

  assert {
    condition     = keys(output.file_paths) == ["a", "b", "c"]
    error_message = "file_paths must be keyed by the files map keys"
  }

  assert {
    condition     = output.file_paths["b"] == "/tmp/tofu-module11-ex2-unit/unit-b.txt"
    error_message = "prefix must be joined with a dash"
  }
}

run "no_prefix_means_no_dash" {
  command = apply

  module {
    source = "../../../06-modules/examples/file-generator"
  }

  assert {
    condition     = output.file_paths["a"] == "/tmp/tofu-module11-ex2-unit/a.txt"
    error_message = "without a prefix the file name is just <key>.txt"
  }
}

run "rejects_empty_files_map" {
  command = plan

  module {
    source = "../../../06-modules/examples/file-generator"
  }

  variables {
    files = {}
  }

  expect_failures = [var.files]
}

run "rejects_bad_permission" {
  command = plan

  module {
    source = "../../../06-modules/examples/file-generator"
  }

  variables {
    file_permission = "644"
  }

  expect_failures = [var.file_permission]
}
