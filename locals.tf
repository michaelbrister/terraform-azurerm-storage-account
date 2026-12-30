locals {
  caf_prefix     = "st"
  generated_name = lower(replace(join("", compact([local.caf_prefix, var.workload, var.environment, var.location_short, var.instance])), "-", ""))
  name           = var.name_override == null ? local.generated_name : lower(var.name_override)
  default_tags = var.enable_default_tags ? {
    Environment = var.environment
    Workload    = var.workload
    ManagedBy   = "Terraform"
  } : {}
  tags = merge(local.default_tags, var.tags)

  general_purpose = var.account_kind == "StorageV2" && var.account_tier == "Standard"
  supports_blobs  = local.general_purpose || var.account_kind == "BlockBlobStorage"
  services = toset(concat(
    local.supports_blobs ? ["blob"] : [],
    local.general_purpose ? ["queue", "table"] : [],
    local.general_purpose || var.account_kind == "FileStorage" ? ["file"] : [],
    var.is_hns_enabled ? ["dfs"] : []
  ))
}
