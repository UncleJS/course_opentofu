variable "config_value" {
  type    = string
  default = "v1"
}

resource "local_file" "config" {
  filename        = "${path.module}/output/config.txt"
  content         = "setting=${var.config_value}\n"
  file_permission = "0644"
}

# Re-runs its provisioner only when the config content changes.
resource "terraform_data" "processor" {
  triggers_replace = [local_file.config.content]

  provisioner "local-exec" {
    command = "echo \"processed ${sha256(local_file.config.content)}\" >> ${path.module}/output/process.log"
  }
}

# Replaced (and re-notifies) whenever the processor is replaced. The
# reference also orders it after the processor, so no depends_on is needed.
resource "terraform_data" "notifier" {
  input = terraform_data.processor.id

  lifecycle {
    replace_triggered_by = [terraform_data.processor]
  }

  provisioner "local-exec" {
    command = "echo \"notified for ${self.input}\" > ${path.module}/output/notified.txt"
  }
}

# Why not triggers_replace = [timestamp()]?
# timestamp() returns a new value on every plan, so the resource would be
# replaced and its provisioner re-run on EVERY apply, and `tofu plan` would
# never show "No changes". That is only acceptable for a deliberate
# "always run" task (for example a smoke test after each deploy); for
# anything else it makes plans noisy and hides real changes. Prefer a
# trigger that changes only when the input really changes (a hash, a
# version variable).
