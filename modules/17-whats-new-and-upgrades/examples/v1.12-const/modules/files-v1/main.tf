resource "terraform_data" "layout" {
  input = "layout v1"
}

output "layout" {
  value = terraform_data.layout.output
}
