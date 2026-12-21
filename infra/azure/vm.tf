# Deny-test identity (attached to VM but has NO Key Vault role) -> Forbidden test
resource "azurerm_user_assigned_identity" "deny_test" {
  name                = "${local.prefix}-deny-test-id"
  location            = local.rg_location
  resource_group_name = local.rg_name
  tags                = local.tags
}

resource "azurerm_linux_virtual_machine" "app" {
  name                            = "${local.prefix}-vm"
  location                        = local.rg_location
  resource_group_name             = local.rg_name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.vm.id]
  tags                            = local.tags

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    name                 = "${local.prefix}-osdisk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  identity {
    type         = "SystemAssigned, UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.deny_test.id]
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    app_port    = var.app_port
    kv_name     = azurerm_key_vault.kv.name
    secret_name = var.signing_secret_name
    public_ip   = azurerm_public_ip.vm.ip_address
    location    = local.rg_location
  }))
}

# VM identity: pull from ACR, read secrets from Key Vault (least privilege)
resource "azurerm_role_assignment" "vm_acr_pull" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_linux_virtual_machine.app.identity[0].principal_id
}

resource "azurerm_role_assignment" "vm_kv_secrets_user" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_virtual_machine.app.identity[0].principal_id
}
