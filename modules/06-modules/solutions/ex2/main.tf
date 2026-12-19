# Module 06 — Exercise 2 solution: one file-set instance per environment.

variable "environments" {
  type = map(object({
    subdir = string
    files  = map(string)
  }))
  default = {
    dev = {
      subdir = "dev"
      files  = { config = "debug = true", notes = "Developer sandbox" }
    }
    staging = {
      subdir = "staging"
      files  = { config = "debug = false", notes = "Pre-production" }
    }
    prod = {
      subdir = "prod"
      files  = { config = "debug = false\nreplicas = 3" }
    }
  }
}

module "env" {
  source   = "../ex1/modules/file-set"
  for_each = var.environments

  output_dir = "${path.root}/output/${each.value.subdir}"
  files      = each.value.files
}

output "all_paths" {
  description = "\"<env>/<key>\" => absolute path"
  value = merge([
    for env, mod in module.env : {
      for key, path in mod.file_paths : "${env}/${key}" => path
    }
  ]...)
}
