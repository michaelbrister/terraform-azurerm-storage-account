# Storage logs belong to the service child resource.
module "diagnostics" {
  source   = "git::https://github.com/michaelbrister/terraform-azurerm-monitor-diagnostic-setting.git?ref=v0.1.0"
  for_each = var.monitoring.enabled ? try(var.monitoring.diagnostics.services, {}) : {}

  workload                       = var.workload
  environment                    = var.environment
  location_short                 = var.location_short
  instance                       = var.instance
  rule_name                      = "st-${each.key}"
  target_resource_id             = "${azurerm_storage_account.this.id}/${each.key}Services/default"
  log_analytics_workspace_id     = var.monitoring.diagnostics.workspace_id
  log_analytics_destination_type = "Dedicated"
  log_categories                 = each.value
}
