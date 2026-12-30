variable "workload" {
  description = "Short workload or application name used in CAF naming (st<workload><environment>[<location_short>][<instance>])."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$", lower(var.workload))) && !strcontains(var.workload, "--")
    error_message = "workload must contain only alphanumeric characters and single hyphens, and cannot start or end with a hyphen."
  }
}

variable "environment" {
  description = "Environment identifier used in CAF naming and default tags (e.g., dev, test, stg, prod)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$", lower(var.environment))) && !strcontains(var.environment, "--")
    error_message = "environment must contain only alphanumeric characters and single hyphens, and cannot start or end with a hyphen."
  }
}

variable "location_short" {
  description = "Optional short Azure region code for CAF naming (e.g., eus, eus2, wus2, weu, neu, uks, cac). Omit to keep names shorter."
  type        = string
  default     = null

  validation {
    condition     = var.location_short == null ? true : can(regex("^[a-z0-9]{2,8}$", lower(var.location_short)))
    error_message = "location_short must be 2 to 8 alphanumeric characters (e.g., eus, eus2, weu)."
  }
}

variable "instance" {
  description = "Optional instance suffix for CAF naming when deploying multiple instances (e.g., 001, 01)."
  type        = string
  default     = null

  validation {
    condition     = var.instance == null ? true : can(regex("^[a-z0-9]{1,6}$", lower(var.instance)))
    error_message = "instance must be 1 to 6 alphanumeric characters (e.g., 001)."
  }
}

variable "name_override" {
  description = "Optional explicit name using the st CAF prefix. Azure length and character limits still apply."
  type        = string
  default     = null

  validation {
    condition = (
      length(var.name_override == null ? local.generated_name : var.name_override) <= 24 &&
      can(regex("^st[a-z0-9]{1,22}$", var.name_override == null ? local.generated_name : lower(var.name_override)))
    )
    error_message = "The resolved name must use the st CAF prefix and contain 3 to 24 characters of lowercase letters and digits."
  }
}

variable "resource_group_name" {
  description = "Resource group name for the storage account."
  type        = string
}

variable "location" {
  description = "Location for the storage account."
  type        = string
}

variable "enable_default_tags" {
  description = "When true, merges default CAF-aligned tags (Environment, Workload, ManagedBy) with var.tags."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Map of resource tags to apply to the resources. Overrides default tags on matching keys."
  type        = map(string)
  default     = {}
}

variable "private_endpoint_enabled" {
  description = "Create a private endpoint and its private DNS zone group."
  type        = bool
  default     = false
  nullable    = false
}

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for the private endpoint. Required when enabled."
  type        = string
  default     = null
  validation {
    condition     = !var.private_endpoint_enabled || try(trimspace(var.private_endpoint_subnet_id) != "", false)
    error_message = "Provide private_endpoint_subnet_id when enabling the private endpoint."
  }
}

variable "private_dns_zone_ids" {
  description = "Private DNS zone resource ID per storage subresource. Use blob, dfs, file, queue or table as keys."
  type        = map(string)
  default     = {}
  nullable    = false
  validation {
    condition     = !var.private_endpoint_enabled || (length(var.private_dns_zone_ids) > 0 && alltrue([for k, id in var.private_dns_zone_ids : contains(local.services, k) && try(trimspace(id) != "", false)]))
    error_message = "Supply a zone ID for each enabled endpoint. DFS requires a hierarchical namespace."
  }
}

variable "account_kind" {
  description = "StorageV2, BlockBlobStorage or FileStorage."
  type        = string
  default     = "StorageV2"
  nullable    = false
  validation {
    condition     = contains(["StorageV2", "BlockBlobStorage", "FileStorage"], var.account_kind)
    error_message = "Choose a supported modern storage account kind."
  }
}

variable "account_tier" {
  description = "Storage performance tier."
  type        = string
  default     = "Standard"
  nullable    = false
  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier) && (var.account_kind == "StorageV2" || var.account_tier == "Premium")
    error_message = "Use Standard or Premium. FileStorage and BlockBlobStorage require Premium."
  }
}

variable "account_replication_type" {
  description = "Storage redundancy option."
  type        = string
  default     = "LRS"
  nullable    = false
  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS", "GZRS", "RAGZRS"], var.account_replication_type) && (var.account_tier != "Premium" || contains(["LRS", "ZRS"], var.account_replication_type))
    error_message = "Use a supported replication type. Premium requires local or zone redundancy."
  }
}

variable "access_tier" {
  description = "Optional standard StorageV2 blob access tier. Omit to use the provider default."
  type        = string
  default     = null
  validation {
    condition     = var.access_tier == null ? true : local.general_purpose && contains(["Hot", "Cool", "Cold", "Smart"], var.access_tier)
    error_message = "Set Hot, Cool, Cold or Smart only for a standard general-purpose account."
  }
}

variable "is_hns_enabled" {
  description = "Enable Data Lake Storage Gen2 hierarchical namespaces."
  type        = bool
  default     = false
  nullable    = false
  validation {
    condition     = !var.is_hns_enabled || local.supports_blobs
    error_message = "Use Standard StorageV2 or Premium BlockBlobStorage for hierarchical namespaces."
  }
}

variable "shared_access_key_enabled" {
  description = "Permit Shared Key authorization when a client requires it."
  type        = bool
  default     = false
  nullable    = false
}

variable "public_network_access_enabled" {
  description = "Allow access through the storage public endpoint. Use network rules to limit sources."
  type        = bool
  default     = false
  nullable    = false
}

variable "infrastructure_encryption_enabled" {
  description = "Enable a second layer of encryption when creating the account."
  type        = bool
  default     = false
  nullable    = false
}

variable "identity" {
  description = "Optional account managed identity."
  type        = object({ type = string, identity_ids = optional(set(string), []) })
  default     = null
  validation {
    condition     = var.identity == null ? true : contains(["SystemAssigned", "UserAssigned", "SystemAssigned, UserAssigned"], var.identity.type) && (strcontains(var.identity.type, "UserAssigned") == (length(var.identity.identity_ids) > 0))
    error_message = "Supply identity IDs exactly when the identity includes UserAssigned."
  }
}

variable "network_rules" {
  description = "Optional deny-by-default firewall for public endpoint traffic."
  type = object({
    ip_rules                   = optional(set(string), [])
    virtual_network_subnet_ids = optional(set(string), [])
    bypass                     = optional(set(string), ["None"])
  })
  default = null
  validation {
    condition     = var.network_rules == null ? true : var.public_network_access_enabled && (!contains(var.network_rules.bypass, "None") || length(var.network_rules.bypass) == 1)
    error_message = "Firewall rules require the public endpoint. Use None alone when disabling bypass."
  }
}

variable "blob_protection" {
  description = "Optional blob and container soft delete with independent retention periods."
  type = object({
    versioning_enabled       = optional(bool, false)
    delete_retention_days    = optional(number, 7)
    container_retention_days = optional(number, 7)
  })
  default = null
  validation {
    condition     = var.blob_protection == null ? true : local.supports_blobs && !(var.is_hns_enabled && var.blob_protection.versioning_enabled) && alltrue([for days in [var.blob_protection.delete_retention_days, var.blob_protection.container_retention_days] : days >= 1 && days <= 365 && floor(days) == days])
    error_message = "Blob protection requires blob support and 1–365 whole days of retention. Hierarchical namespaces cannot use versioning."
  }
}

variable "containers" {
  description = "Private blob containers keyed by name."
  type        = map(object({ metadata = optional(map(string), {}) }))
  default     = {}
  nullable    = false
  validation {
    condition     = length(var.containers) == 0 || (local.supports_blobs && alltrue([for name in keys(var.containers) : can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", name)) && !strcontains(name, "--")]))
    error_message = "Check containers names, account compatibility."
  }
}

variable "queues" {
  description = "Storage queues keyed by name."
  type        = map(object({ metadata = optional(map(string), {}) }))
  default     = {}
  nullable    = false
  validation {
    condition     = length(var.queues) == 0 || (local.general_purpose && alltrue([for name in keys(var.queues) : can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", name)) && !strcontains(name, "--")]))
    error_message = "Check queues names, account compatibility."
  }
}

variable "file_shares" {
  description = "SMB file shares keyed by name with quotas in GiB."
  type        = map(object({ quota_gib = number, metadata = optional(map(string), {}) }))
  default     = {}
  nullable    = false
  validation {
    condition     = length(var.file_shares) == 0 || (contains(local.services, "file") && alltrue([for name in keys(var.file_shares) : can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", name)) && !strcontains(name, "--")]) && alltrue([for share in values(var.file_shares) : share.quota_gib >= 1 && floor(share.quota_gib) == share.quota_gib]))
    error_message = "Check file shares names, account compatibility and positive integer quotas."
  }
}

variable "tables" {
  description = "Table names."
  type        = set(string)
  default     = []
  nullable    = false
  validation {
    condition     = length(var.tables) == 0 || (local.general_purpose && alltrue([for name in var.tables : can(regex("^[A-Za-z][A-Za-z0-9]{2,62}$", name)) && !strcontains(name, "--")]))
    error_message = "Check tables names, account compatibility."
  }
}

variable "monitoring" {
  description = "Optional metric rules scoped to this resource. Per-rule action groups override the shared list."
  type = object({
    activity_alerts = optional(map(object({
      enabled          = optional(bool, true)
      operation_name   = string
      status           = optional(string)
      action_group_ids = optional(list(string))
    })), {})
    diagnostics = optional(object({
      workspace_id = string
      services     = map(set(string))
    }))
    enabled          = optional(bool, true)
    instance         = optional(string)
    action_group_ids = optional(list(string), [])
    alerts = optional(map(object({
      metric_name    = string
      aggregation    = optional(string, "Average")
      operator       = optional(string, "GreaterThanOrEqual")
      threshold      = optional(number)
      severity_alias = optional(string)
      dynamic_threshold = optional(object({
        alert_sensitivity        = optional(string, "Medium")
        evaluation_total_count   = optional(number, 4)
        evaluation_failure_count = optional(number, 4)
        ignore_data_before       = optional(string)
      }))
      severity           = optional(number, 2)
      enabled            = optional(bool, true)
      description        = optional(string)
      frequency          = optional(string, "PT1M")
      window_size        = optional(string, "PT5M")
      runbook_url        = optional(string)
      webhook_properties = optional(map(string), {})
      dimensions         = optional(map(object({ operator = optional(string, "Include"), values = list(string) })), {})
      action_group_ids   = optional(list(string))
    })), {})
  })
  default  = {}
  nullable = false
  validation {
    condition     = alltrue([for alert in values(var.monitoring.alerts) : (alert.threshold == null) != (alert.dynamic_threshold == null)])
    error_message = "Each alert requires either threshold or dynamic_threshold."
  }
  validation {
    condition = var.monitoring.diagnostics == null ? true : (
      length(var.monitoring.diagnostics.services) > 0 && alltrue([for service, categories in var.monitoring.diagnostics.services :
        contains(local.services, service) && service != "dfs" && length(categories) > 0 && alltrue([for category in categories : contains(["StorageRead", "StorageWrite", "StorageDelete"], category)])
      ])
    )
    error_message = "Choose supported blob, file, queue or table services with StorageRead, StorageWrite or StorageDelete categories."
  }
}
