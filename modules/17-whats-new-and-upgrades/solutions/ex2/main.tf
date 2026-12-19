# Exercise 2 solution: a caller still on the old input name gets a warning,
# a caller on the new name gets none, and both produce the same result.

module "old_caller" {
  source = "./modules/bucket-name"

  name_prefix = "billing" # deprecated: warns
}

module "new_caller" {
  source = "./modules/bucket-name"

  prefix = "billing"
}

output "names" {
  value = [module.old_caller.name, module.new_caller.name]
}
