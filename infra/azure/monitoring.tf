resource "azurerm_log_analytics_workspace" "main" {
  name                = "${local.prefix}-law"
  location            = local.rg_location
  resource_group_name = local.rg_name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

# Azure Monitor Agent on the VM
resource "azurerm_virtual_machine_extension" "ama" {
  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.app.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  automatic_upgrade_enabled  = true
  tags                       = local.tags
}

# Data collection rule: container logs arrive via syslog (docker --log-driver syslog, tag=shopnest)
resource "azurerm_monitor_data_collection_rule" "syslog" {
  name                = "${local.prefix}-dcr"
  location            = local.rg_location
  resource_group_name = local.rg_name
  tags                = local.tags

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.main.id
      name                  = "law"
    }
  }

  data_flow {
    streams      = ["Microsoft-Syslog"]
    destinations = ["law"]
  }

  data_sources {
    syslog {
      name           = "shopnest-syslog"
      facility_names = ["daemon", "user"]
      log_levels     = ["*"]
      streams        = ["Microsoft-Syslog"]
    }
  }
}

resource "azurerm_monitor_data_collection_rule_association" "vm" {
  name                    = "${local.prefix}-dcra"
  target_resource_id      = azurerm_linux_virtual_machine.app.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.syslog.id
  depends_on              = [azurerm_virtual_machine_extension.ama]
}

resource "azurerm_monitor_action_group" "email" {
  name                = "${local.prefix}-ag"
  resource_group_name = local.rg_name
  short_name          = "cap01ag"
  tags                = local.tags

  email_receiver {
    name          = "owner"
    email_address = var.alert_email
  }
}

# Log search alert: idor_probe >= 20 in 5 min
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "idor" {
  name                  = "${local.prefix}-idor-probe-spike"
  location              = local.rg_location
  resource_group_name   = local.rg_name
  scopes                = [azurerm_log_analytics_workspace.main.id]
  description           = "IDOR probes >= 20 in 5 minutes"
  severity              = 2
  evaluation_frequency  = "PT5M"
  window_duration       = "PT5M"
  skip_query_validation = true
  tags                  = local.tags

  criteria {
    query                   = <<-KQL
      Syslog
      | where ProgramName == "shopnest"
      | where SyslogMessage has "idor_probe"
    KQL
    time_aggregation_method = "Count"
    threshold               = 20
    operator                = "GreaterThanOrEqual"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.email.id]
  }
}

# Log search alert: /health failures (cron on the VM logs HEALTH_FAIL every minute it fails)
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "health" {
  name                  = "${local.prefix}-health-fail"
  location              = local.rg_location
  resource_group_name   = local.rg_name
  scopes                = [azurerm_log_analytics_workspace.main.id]
  description           = "/health failed on the Azure VM"
  severity              = 1
  evaluation_frequency  = "PT1M"
  window_duration       = "PT5M"
  skip_query_validation = true
  tags                  = local.tags

  criteria {
    query                   = <<-KQL
      Syslog
      | where ProgramName == "shopnest-health"
      | where SyslogMessage has "HEALTH_FAIL"
    KQL
    time_aggregation_method = "Count"
    threshold               = 1
    operator                = "GreaterThanOrEqual"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.email.id]
  }
}

# Platform metric alert (second metric for AC-10)
resource "azurerm_monitor_metric_alert" "cpu" {
  name                = "${local.prefix}-vm-cpu-high"
  resource_group_name = local.rg_name
  scopes              = [azurerm_linux_virtual_machine.app.id]
  description         = "VM CPU > 80% for 5 minutes"
  frequency           = "PT1M"
  window_size         = "PT5M"
  tags                = local.tags

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  action {
    action_group_id = azurerm_monitor_action_group.email.id
  }
}
