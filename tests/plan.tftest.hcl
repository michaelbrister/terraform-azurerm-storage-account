mock_provider "azurerm" {}
variables {
  workload            = "Orders"
  environment         = "dev"
  location            = "eastus"
  location_short      = "eus"
  instance            = "01"
  resource_group_name = "rg-orders-dev"
}
run "private_defaults" {
  command = plan
  assert {
    condition = (
      output.name == "stordersdeveus01" &&
      azurerm_storage_account.this.account_kind == "StorageV2" &&
      azurerm_storage_account.this.account_replication_type == "LRS" &&
      !azurerm_storage_account.this.shared_access_key_enabled &&
      !azurerm_storage_account.this.public_network_access_enabled &&
      one(azurerm_storage_account.this.network_rules).default_action == "Deny" &&
      !azurerm_storage_account.this.allow_nested_items_to_be_public &&
      azurerm_storage_account.this.https_traffic_only_enabled &&
      azurerm_storage_account.this.min_tls_version == "TLS1_2" &&
      length(module.private_endpoint) == 0 && length(module.monitor_metric_alert) == 0
    )
    error_message = "Storage must be private and HTTPS only by default."
  }
}
run "data_services" {
  command = plan
  variables {
    containers      = { documents = {} }
    queues          = { incoming = {} }
    tables          = ["Orders"]
    file_shares     = { reports = { quota_gib = 100 } }
    identity        = { type = "SystemAssigned" }
    blob_protection = { versioning_enabled = true }
  }
  assert {
    condition = (
      azurerm_storage_container.this["documents"].container_access_type == "private" &&
      azurerm_storage_share.this["reports"].quota == 100 &&
      length(output.queue_ids) == 1 && length(output.table_ids) == 1 &&
      one(azurerm_storage_account.this.blob_properties).versioning_enabled &&
      one(azurerm_storage_account.this.identity).type == "SystemAssigned"
    )
    error_message = "Expected private containers, queues, tables, shares, identity and versioning."
  }
}
run "private_data_lake" {
  command = plan
  variables {
    is_hns_enabled             = true
    private_endpoint_enabled   = true
    private_endpoint_subnet_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Network/virtualNetworks/vnet-orders/subnets/private"
    private_dns_zone_ids = {
      blob = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"
      dfs  = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.Network/privateDnsZones/privatelink.dfs.core.windows.net"
    }
    monitoring = {
      alerts          = { storage-availability = { metric_name = "Availability", operator = "LessThan", threshold = 99 } }
      activity_alerts = { storage-delete = { operation_name = "Microsoft.Storage/storageAccounts/delete" } }
      diagnostics     = { workspace_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.OperationalInsights/workspaces/law-orders", services = { blob = ["StorageRead", "StorageWrite"], file = ["StorageDelete"] } }
    }
  }
  assert {
    condition     = length(module.private_endpoint) == 2 && module.private_endpoint["blob"].name == "pep-st-orders-blob-dev-eus-01" && module.private_endpoint["dfs"].name == "pep-st-orders-dfs-dev-eus-01" && length(output.monitor_metric_alert_ids) == 1 && length(output.diagnostic_setting_ids) == 2 && length(output.activity_alert_ids) == 1
    error_message = "Check service-specific endpoint names and monitoring."
  }
}
run "firewall" {
  command = plan
  variables {
    public_network_access_enabled = true
    network_rules                 = { ip_rules = ["203.0.113.1"] }
  }
  assert {
    condition     = one(azurerm_storage_account.this.network_rules).default_action == "Deny"
    error_message = "The firewall must default to deny."
  }
}
