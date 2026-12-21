# STEP 1 (Azure): creates the Storage Account + container for Terraform remote state.
# Run ONCE with local state:  terraform init && terraform apply
terraform {
  required_version = ">= 1.10"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.117"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

variable "subscription_id" { type = string }
variable "location" { type = string }
variable "learner_id" { type = string }
variable "owner" { type = string }
variable "expiry" { type = string }
variable "env" {
  type    = string
  default = "dev"
}
variable "create_resource_group" {
  description = "true = create a new state RG. false = use the RG your trainer gave you."
  type        = bool
  default     = true
}
variable "existing_resource_group_name" {
  type    = string
  default = ""
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

locals {
  prefix = lower("cap01-${var.learner_id}")
  alnum  = replace(local.prefix, "-", "")
  tags = {
    Project  = "RetailCustomerPortal"
    Owner    = var.owner
    Capstone = "CAP01"
    Env      = var.env
    Expiry   = var.expiry
  }
  rg_name = var.create_resource_group ? azurerm_resource_group.state[0].name : var.existing_resource_group_name
}

resource "random_string" "sfx" {
  length  = 4
  upper   = false
  special = false
}

resource "azurerm_resource_group" "state" {
  count    = var.create_resource_group ? 1 : 0
  name     = "${local.prefix}-tfstate-rg"
  location = var.location
  tags     = local.tags
}

resource "azurerm_storage_account" "state" {
  name                            = substr("${local.alnum}tf${random_string.sfx.result}", 0, 24)
  resource_group_name             = local.rg_name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = local.tags
}

resource "azurerm_storage_container" "state" {
  name                  = "tfstate"
  storage_account_name  = azurerm_storage_account.state.name
  container_access_type = "private"
}

output "resource_group_name" { value = local.rg_name }
output "storage_account_name" { value = azurerm_storage_account.state.name }
output "container_name" { value = azurerm_storage_container.state.name }
