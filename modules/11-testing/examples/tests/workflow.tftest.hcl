# ============================================================
# tests/workflow.tftest.hcl
#
# Multi-step scenario on real (local) resources:
#  - run.<name>.<output> passes values between run blocks
#  - plan_options { replace } forces replacement (like -replace)
#  - plan_options { mode = refresh-only } checks for drift
# Runs share one state per file; everything is destroyed at the
# end of the file, in reverse run order.
# ============================================================

variables {
  project_name = "workflow-test"
  environment  = "dev"
  output_dir   = "/tmp/tofu-test-module11-workflow"
  file_count   = 2
}

run "create" {
  command = apply
}

# Re-applying with no changes must keep the same ID (keepers unchanged).
run "id_is_stable" {
  command = apply

  # run.<name>.<output> works in a variables block. A test-only variable
  # (not declared in the module) can then be used in assertions.
  variables {
    previous_id = run.create.project_id
  }

  assert {
    condition     = output.project_id == var.previous_id
    error_message = "project_id changed although keepers did not"
  }
}

# Values from an earlier run can feed the variables of a later run.
# Note: OpenTofu keeps the outputs of the LATEST apply run per state, so
# after "id_is_stable" applied, run.create is no longer available here.
run "reuse_previous_output" {
  command = plan

  variables {
    project_name = "${run.id_is_stable.project_name}-copy"
  }

  assert {
    condition     = var.project_name == "workflow-test-copy"
    error_message = "project_name should be built from run.id_is_stable's output"
  }
}

# Same as: tofu apply -replace=random_id.project
run "force_new_project_id" {
  command = apply

  plan_options {
    replace = [random_id.project]
  }

  variables {
    previous_id = run.id_is_stable.project_id
  }

  assert {
    condition     = output.project_id != var.previous_id
    error_message = "replace should have generated a new project_id"
  }
}

# Same as: tofu plan -refresh-only (reads real state, proposes no changes)
run "no_drift" {
  command = plan

  plan_options {
    mode = refresh-only
  }

  assert {
    condition     = output.service_count == 2
    error_message = "refresh-only plan should still see both service files"
  }
}
