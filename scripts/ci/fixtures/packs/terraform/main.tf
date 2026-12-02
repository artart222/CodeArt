terraform {
  required_version = ">= 1.5"
}

locals {
  greeting = "hello"
}

output "greeting" {
  value = local.greeting
}
