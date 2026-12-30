resource "azurerm_storage_account" "this" {
  name                     = local.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_kind             = var.account_kind
  account_tier             = var.account_tier
  account_replication_type = var.account_replication_type
  access_tier              = var.access_tier
  is_hns_enabled           = var.is_hns_enabled
  tags                     = local.tags

  https_traffic_only_enabled        = true
  min_tls_version                   = "TLS1_2"
  allow_nested_items_to_be_public   = false
  cross_tenant_replication_enabled  = false
  local_user_enabled                = false
  default_to_oauth_authentication   = true
  shared_access_key_enabled         = var.shared_access_key_enabled
  public_network_access_enabled     = var.public_network_access_enabled
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled

  dynamic "identity" {
    for_each = var.identity[*]
    content {
      type         = identity.value.type
      identity_ids = length(identity.value.identity_ids) == 0 ? null : identity.value.identity_ids
    }
  }

  # Trusted service bypass must be explicitly requested by the caller.
  #trivy:ignore:AZU-0010
  network_rules {
    default_action             = var.public_network_access_enabled && var.network_rules == null ? "Allow" : "Deny"
    bypass                     = try(var.network_rules.bypass, ["None"])
    ip_rules                   = try(var.network_rules.ip_rules, [])
    virtual_network_subnet_ids = try(var.network_rules.virtual_network_subnet_ids, [])
  }

  dynamic "blob_properties" {
    for_each = var.blob_protection[*]
    content {
      versioning_enabled = blob_properties.value.versioning_enabled
      delete_retention_policy {
        days = blob_properties.value.delete_retention_days
      }
      container_delete_retention_policy {
        days = blob_properties.value.container_retention_days
      }
    }
  }
}
