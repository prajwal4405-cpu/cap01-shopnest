# ---------- Azure Container Registry (admin user disabled) ----------
resource "azurerm_container_registry" "acr" {
  name                = local.acr_name
  resource_group_name = local.rg_name
  location            = local.rg_location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.tags
}

# ---------- Key Vault (RBAC mode, soft-delete on) ----------
resource "azurerm_key_vault" "kv" {
  name                       = local.kv_name
  location                   = local.rg_location
  resource_group_name        = local.rg_name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  enable_rbac_authorization  = true
  soft_delete_retention_days = 7
  purge_protection_enabled   = false
  tags                       = local.tags
}

# You (the person running terraform) can create the secret with az CLI
resource "azurerm_role_assignment" "deployer_kv_officer" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# NOTE: the signing key secret is NOT created by Terraform (keeps it out of tfstate).
# Use scripts/upload-signing-key-azure.sh  (az keyvault secret set ...)

# ---------- Storage: private blob, TLS 1.2+ ----------
resource "azurerm_storage_account" "app" {
  name                            = local.storage_name
  resource_group_name             = local.rg_name
  location                        = local.rg_location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = local.tags
}

resource "azurerm_storage_container" "app" {
  name                  = "shopnest-private"
  storage_account_name  = azurerm_storage_account.app.name
  container_access_type = "private"
}
