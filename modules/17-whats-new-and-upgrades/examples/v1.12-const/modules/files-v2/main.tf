resource "terraform_data" "layout" {
  input = "layout v2"
}

output "layout" {
  value = terraform_data.layout.output
}
