# ============================================================
# Capstone starter — one service of the fleet.
# ============================================================

# TODO (Milestone 2): random_id "service" (byte_length 4, prefix "<name>-").
# TODO (Milestone 4): never destroy it in prod (dynamic prevent_destroy).

resource "local_file" "config" {
  filename             = "${var.output_dir}/${var.name}/service.conf"
  file_permission      = "0640"
  directory_permission = "0750"

  # TODO (Milestone 2): render templates/service.conf.tftpl with templatefile().
  content = "name = ${var.name}\n"

  # TODO (Milestone 4): preconditions (prod: replicas >= 2, no debug logging)
  # and a postcondition on the rendered content.
}

# TODO (Milestone 3): terraform_data "deployment", replaced on a new release
# (triggers_replace) and whenever local_file.config is replaced
# (lifecycle.replace_triggered_by).

# TODO (Milestone 4): check "non_prod_is_small" (warn above 3 replicas outside prod).
