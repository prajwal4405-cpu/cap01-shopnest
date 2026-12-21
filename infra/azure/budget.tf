resource "azurerm_consumption_budget_resource_group" "main" {
  name              = "${local.prefix}-budget"
  resource_group_id = local.rg_id
  amount            = var.budget_amount
  time_grain        = "Monthly"

  time_period {
    start_date = "${formatdate("YYYY-MM", timestamp())}-01T00:00:00Z"
  }

  dynamic "notification" {
    for_each = [50, 80, 100]
    content {
      enabled        = true
      threshold      = notification.value
      operator       = "GreaterThanOrEqualTo"
      threshold_type = "Actual"
      contact_emails = [var.alert_email]
    }
  }

  lifecycle {
    ignore_changes = [time_period] # keeps plan clean (AC-07)
  }
}
