# GitHub Actions -> Azure with OIDC via a user-assigned managed identity
# (no client secret, no App Registration permissions needed)
resource "azurerm_user_assigned_identity" "github" {
  name                = "${local.prefix}-github-id"
  location            = local.rg_location
  resource_group_name = local.rg_name
  tags                = local.tags
}

resource "azurerm_federated_identity_credential" "main_branch" {
  name                = "github-main"
  resource_group_name = local.rg_name
  parent_id           = azurerm_user_assigned_identity.github.id
  issuer              = "https://token.actions.githubusercontent.com"
  audience            = ["api://AzureADTokenExchange"]
  subject             = "repo:${var.github_repo}:ref:refs/heads/main"
}

resource "azurerm_federated_identity_credential" "production_env" {
  name                = "github-production"
  resource_group_name = local.rg_name
  parent_id           = azurerm_user_assigned_identity.github.id
  issuer              = "https://token.actions.githubusercontent.com"
  audience            = ["api://AzureADTokenExchange"]
  subject             = "repo:${var.github_repo}:environment:production"
  depends_on          = [azurerm_federated_identity_credential.main_branch] # must not be created in parallel
}

resource "azurerm_role_assignment" "github_acr_push" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPush"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
}

resource "azurerm_role_assignment" "github_vm_runcommand" {
  scope                = azurerm_linux_virtual_machine.app.id
  role_definition_name = "Virtual Machine Contributor"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
}

resource "azurerm_role_assignment" "github_rg_reader" {
  scope                = local.rg_id
  role_definition_name = "Reader"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
}
