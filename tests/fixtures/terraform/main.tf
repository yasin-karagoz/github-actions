# Fixture module used by the self-test workflow. It uses only built-in
# Terraform features so `terraform init` needs no provider downloads.

terraform {
  required_version = ">= 1.9"
}

variable "name" {
  description = "Service name."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}[a-z0-9]$", var.name))
    error_message = "name must be 3-32 lowercase letters, digits or dashes."
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

locals {
  labels = {
    "app.kubernetes.io/name"       = var.name
    "app.kubernetes.io/managed-by" = "terraform"
    environment                    = var.environment
  }
  replicas = var.environment == "prod" ? 3 : 1
}

resource "terraform_data" "service" {
  input = {
    name     = var.name
    labels   = local.labels
    replicas = local.replicas
  }
}

output "labels" {
  value = local.labels
}

output "replicas" {
  value = local.replicas
}
