# ============================================================
# tests/fixtures.tftest.hcl
#
# Mocking data sources and modules:
#  - mock_data sets defaults for every data source of a type
#  - override_data pins one data source in one run
#  - override_module replaces a whole module call's outputs
#  - overrides inside mock_provider (1.9+) are scoped to it
# No file is read: the local provider is mocked.
# ============================================================

mock_provider "local" {
  mock_data "local_file" {
    defaults = {
      content = "line one\nline two\n"
    }
  }
}

variables {
  path = "/does/not/exist.txt" # never read: the provider is mocked
}

run "mock_data_defaults" {
  command = plan

  module {
    source = "./tests/fixtures/reader"
  }

  assert {
    condition     = output.line_count == 2
    error_message = "mock_data default has 2 non-empty lines"
  }
}

run "override_data_in_one_run" {
  command = plan

  module {
    source = "./tests/fixtures/reader"
  }

  override_data {
    target = data.local_file.input
    values = {
      content = "a\nb\nc\n"
    }
  }

  assert {
    condition     = output.line_count == 3
    error_message = "override_data should win over mock_data defaults"
  }
}

run "override_module_outputs" {
  command = plan

  module {
    source = "./tests/fixtures/reader"
  }

  # The stats module is not evaluated; its outputs are replaced.
  override_module {
    target = module.stats
    outputs = {
      line_count = 42
    }
  }

  assert {
    condition     = output.line_count == 42
    error_message = "override_module should replace module.stats outputs"
  }
}
