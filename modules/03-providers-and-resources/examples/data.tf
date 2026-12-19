# A data source that reads a file this configuration creates. Because
# `filename` refers to local_file.index, OpenTofu cannot read it during plan
# while the file is still to be created or changed; the plan shows
# "will be read during apply" and the read happens after local_file.index.
data "local_file" "index_readback" {
  filename = local_file.index.filename
}

locals {
  # Provider-defined function (OpenTofu 1.7+) from hashicorp/local 2.5+.
  # Checking a directory that this configuration itself creates would flip
  # from false to true after the first apply, so check one that ships with it.
  templates_dir_exists = provider::local::direxists("${path.module}/templates")

  # Built-in provider functions under provider::terraform:: (OpenTofu 1.10+).
  # decode_tfvars parses .tfvars syntax into an object.
  team_defaults = provider::terraform::decode_tfvars(<<-EOT
    owner = "platform-team"
    tier  = "standard"
  EOT
  )
}

resource "local_file" "team_defaults" {
  filename        = "${var.output_dir}/team-defaults.json"
  content         = jsonencode(local.team_defaults)
  file_permission = "0644"
}
