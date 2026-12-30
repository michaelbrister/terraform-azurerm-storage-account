provider "azurerm" {
  features {}
  storage_use_azuread = true
}

module "storage" {
  source                   = "../.."
  workload                 = "orders"
  environment              = "prod"
  location_short           = "eus"
  instance                 = "01"
  resource_group_name      = "rg-orders-prod"
  location                 = "eastus"
  name_override            = var.storage_account_name
  account_replication_type = "ZRS"
  identity                 = { type = "SystemAssigned" }
  blob_protection          = { versioning_enabled = true, delete_retention_days = 14, container_retention_days = 14 }
  containers               = { documents = { metadata = { owner = "orders" } } }
  queues                   = { incoming = {} }
  tables                   = ["Orders"]
  file_shares              = { reports = { quota_gib = 100 } }

  private_endpoint_enabled   = true
  private_endpoint_subnet_id = var.subnet_id
  private_dns_zone_ids       = var.zone_ids

  monitoring = {
    action_group_ids = [var.action_group_id]
    alerts = {
      storage-availability = {
        metric_name = "Availability"
        operator    = "LessThan"
        threshold   = 99
      }
    }
    activity_alerts = { storage-delete = { operation_name = "Microsoft.Storage/storageAccounts/delete", status = "Succeeded" } }
    diagnostics = {
      workspace_id = var.workspace_id
      services = {
        blob  = ["StorageWrite", "StorageDelete"]
        queue = ["StorageRead", "StorageWrite", "StorageDelete"]
      }
    }
  }
}
