# terraform_data is built into OpenTofu (provider terraform.io/builtin/terraform),
# so it needs no required_providers entry. It replaces null_resource.

resource "terraform_data" "build" {
  # Any change to triggers_replace replaces this resource (and re-runs its
  # creation-time provisioners).
  triggers_replace = [var.build_version]

  # input is stored in state and copied to the read-only `output` attribute.
  input = {
    version      = var.build_version
    environments = keys(var.environments)
  }

  provisioner "local-exec" {
    command = "echo \"build ${self.input.version} for ${join(",", self.input.environments)}\" >> ${var.output_dir}/build.log"
  }

  # The index file must exist before the provisioner writes next to it.
  depends_on = [local_file.index]
}
