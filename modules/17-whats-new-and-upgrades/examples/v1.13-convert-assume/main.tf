# Module 17 — convert() and the assume* functions (OpenTofu 1.13+)

variable "raw_ports" {
  description = "Ports as strings, e.g. from a CSV or an external system."
  type        = list(string)
  default     = ["80", "443", "443"]
}

locals {
  # convert() takes any type constraint, nested types included.
  ports = convert(var.raw_ports, set(number))

  services = convert(
    [{ name = "web", port = "80" }, { name = "api", port = "8443" }],
    list(object({ name = string, port = number }))
  )
}

# terraform_data.output is unknown until apply, so its length is unknown too.
resource "terraform_data" "zones" {
  input = ["zone-a", "zone-b"]
}

# Without assumelistlength(), count would fail with "Invalid count argument".
# The assumption is checked during apply: a list of another length is an error.
resource "terraform_data" "per_zone" {
  count = length(assumelistlength(tolist(terraform_data.zones.output), 2, 2))
  input = "subnet-${count.index}"
}

output "ports" {
  value = local.ports
}

output "services" {
  value = local.services
}

output "zone_id_prefix_checked" {
  # Fails at apply if the id does not start with the promised prefix.
  value = assumestringprefix("zone-${terraform_data.zones.id}", "zone-")
}
