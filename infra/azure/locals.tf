resource "random_string" "sfx" {
  length  = 4
  upper   = false
  special = false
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

  rg_name     = var.create_resource_group ? azurerm_resource_group.main[0].name : data.azurerm_resource_group.existing[0].name
  rg_id       = var.create_resource_group ? azurerm_resource_group.main[0].id : data.azurerm_resource_group.existing[0].id
  rg_location = var.create_resource_group ? azurerm_resource_group.main[0].location : data.azurerm_resource_group.existing[0].location

  # globally-unique names (letters+digits only)
  acr_name     = substr("${local.alnum}acr${random_string.sfx.result}", 0, 50)
  kv_name      = "${substr(local.alnum, 0, 18)}kv${random_string.sfx.result}"
  storage_name = "${substr(local.alnum, 0, 18)}st${random_string.sfx.result}"
}
