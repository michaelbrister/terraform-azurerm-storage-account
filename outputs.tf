output "id" {
  description = "Storage account id."
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "Storage account name."
  value       = azurerm_storage_account.this.name
}

output "location" {
  description = "Storage account location."
  value       = azurerm_storage_account.this.location
}

output "resource_group_name" {
  description = "Storage account resource group name."
  value       = azurerm_storage_account.this.resource_group_name
}

output "primary_blob_endpoint" {
  description = "Storage account primary blob endpoint."
  value       = azurerm_storage_account.this.primary_blob_endpoint
}

output "primary_dfs_endpoint" {
  description = "Storage account primary dfs endpoint."
  value       = azurerm_storage_account.this.primary_dfs_endpoint
}

output "primary_file_endpoint" {
  description = "Storage account primary file endpoint."
  value       = azurerm_storage_account.this.primary_file_endpoint
}

output "primary_queue_endpoint" {
  description = "Storage account primary queue endpoint."
  value       = azurerm_storage_account.this.primary_queue_endpoint
}

output "primary_table_endpoint" {
  description = "Storage account primary table endpoint."
  value       = azurerm_storage_account.this.primary_table_endpoint
}

output "principal_id" {
  description = "System-assigned identity principal, when configured."
  value       = try(azurerm_storage_account.this.identity[0].principal_id, null)
}

output "container_ids" {
  description = "Container IDs keyed by name or service."
  value       = { for k, v in azurerm_storage_container.this : k => v.id }
}

output "queue_ids" {
  description = "Queue IDs keyed by name or service."
  value       = { for k, v in azurerm_storage_queue.this : k => v.id }
}

output "table_ids" {
  description = "Table IDs keyed by name or service."
  value       = { for k, v in azurerm_storage_table.this : k => v.id }
}

output "file_share_ids" {
  description = "File share IDs keyed by name or service."
  value       = { for k, v in azurerm_storage_share.this : k => v.id }
}

output "private_endpoint_ids" {
  description = "Private endpoint IDs keyed by name or service."
  value       = { for k, v in module.private_endpoint : k => v.id }
}

output "monitor_metric_alert_ids" {
  description = "Monitor metric alert IDs keyed by name or service."
  value       = { for k, v in module.monitor_metric_alert : k => v.id }
}

output "diagnostic_setting_ids" {
  description = "Diagnostic setting IDs keyed by name or service."
  value       = { for k, v in module.diagnostics : k => v.id }
}

output "activity_alert_ids" {
  description = "Activity alert IDs keyed by name or service."
  value       = { for k, v in module.activity_alert : k => v.id }
}
