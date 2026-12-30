# Azure Storage Account

Creates an Azure storage account with optional data services, private endpoints and monitoring. The caller supplies an existing resource group and configures AzureRM.

## Quick start

```hcl
provider "azurerm" {
  features {}
  storage_use_azuread = true
}

module "storage" {
  source              = "../../terraform-azurerm-storage-account"
  workload            = "orders"
  environment         = "dev"
  location            = "eastus"
  location_short      = "eus"
  instance            = "01"
  resource_group_name = "rg-orders-dev"
}
```

This generates `stordersdeveus01`. Account names are globally unique. The module removes hyphens from the CAF components, lowercases them and requires a final length of 3–24 characters. Use a unique `instance` or an explicit `name_override` beginning with `st`. Caller tags override Environment, Workload and ManagedBy. Set `enable_default_tags = false` to use only caller tags.

## Account and access

The default account is Standard StorageV2 with locally redundant storage. HTTPS and TLS 1.2 are required. Public network access, anonymous blob access, cross-tenant replication, local users and Shared Key access default to disabled. No private endpoint is created unless requested. The [basic example](examples/basic) therefore needs a network path before clients can access data.

Configure an identity with suitable Azure data roles for operations that need the data plane. The account's own optional managed identity does not grant access to Terraform or consumers. Protect Terraform state and saved plans even though the module exports no keys or connection strings.

- `account_kind`, `account_tier` and `account_replication_type` select the storage configuration. Premium FileStorage and BlockBlobStorage are supported. Check regional availability before deployment.
- `blob_protection` enables soft delete for blobs and containers. Retention defaults to seven days for each. Set `versioning_enabled` within it to opt into versioning. Leave versioning off with `is_hns_enabled`.
- `containers` and `queues` are maps keyed by name with optional metadata. `tables` is a set of names. `file_shares` is a map of SMB shares with a positive integer `quota_gib` and optional metadata.
- When public network access is enabled, supply `network_rules` to restrict the endpoint. The firewall uses a deny default. Without rules, public network access permits connections from any network, subject to authorization.

## Private endpoints

Use one zone resource ID per service. For a Data Lake account, configure both blob and DFS endpoints.

```hcl
is_hns_enabled             = true
private_endpoint_enabled   = true
private_endpoint_subnet_id = module.private_endpoints_subnet.id
private_dns_zone_ids = {
  blob = module.blob_dns.id
  dfs  = module.dfs_dns.id
}
```

Other keys are `file`, `queue` and `table`. Link each service's private DNS zone to the consuming VNet. See [Azure Storage private endpoints](https://learn.microsoft.com/en-us/azure/storage/common/storage-private-endpoints).

## Monitoring and outputs

The [complete example](examples/complete) configures all four data services, service-specific private endpoints, a metric alert, a deletion alert and service logs. Supply existing network, workspace and action group IDs. The caller manages DNS links and RBAC.

- `monitoring.alerts` accepts static and dynamic criteria scoped to Microsoft.Storage/storageAccounts. See [supported account metrics](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/supported-metrics/microsoft-storage-storageaccounts-metrics).
- `monitoring.activity_alerts` matches administrative operations. Rules use `monitoring.action_group_ids` unless overridden per rule.
- `monitoring.diagnostics` accepts a workspace ID and a map of services to StorageRead, StorageWrite or StorageDelete categories. DFS logs use the blob service. Log ingestion may incur charges.
- Omitting monitoring creates no alerts or diagnostics. The module exports the account ID, name, region, resource group, primary service endpoints, identity principal ID and maps of child resource IDs. See [outputs.tf](outputs.tf).

## Dependencies and tests

Terraform 1.9+, AzureRM ~> 4.81 and Go 1.26+ for Terratest. Terraform downloads the following dependencies from GitHub at v0.1.0 during initialization, including when optional features are disabled.

- `terraform-azurerm-private-endpoint`
- `terraform-azurerm-monitor-metric-alert`
- `terraform-azurerm-monitor-activity-log-alert`
- `terraform-azurerm-monitor-diagnostic-setting`

Run from this module directory. Tests run in temporary directories, validate both examples and use mocked AzureRM plans. Offline mode runs input and naming checks only.

```sh
terraform fmt -recursive -check
(cd test && go test -count=1 ./...)
(cd test && TERRATEST_OFFLINE=true go test -count=1 ./...)
```

### Local Floci lifecycle test

With Floci Azure running at `https://localhost:4577` and its TLS certificate trusted, run this from the module directory.

```sh
(cd test && FLOCI_TEST=true go test -count=1 -timeout 20m -run '^TestFlociStorageLifecycle$' -v ./...)
```

The opt-in test checks the local management and sign-in endpoints, creates a uniquely named temporary resource group and storage account, changes a tag in place and checks for a clean refreshed plan after each apply. It destroys both resources and verifies that Floci returns HTTP 404 for both IDs. It uses isolated local state and dummy credentials. Offline mode skips it.

The fixture sets AzureRM 4.81.0's `features.storage.data_plane_available` to false. This tests the account management lifecycle only. It does not exercise blob data, child services, private endpoints or monitoring.

## Module checks

Run `make docs` after changing the interface. Run `make check` for formatting, validation, TFLint, mocked tests, documentation drift and a Trivy configuration scan. Run `make test-integration` for the provider-backed mock suite. See the CI workflow for tool versions.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | ~> 4.81 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | ~> 4.81 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_activity_alert"></a> [activity\_alert](#module\_activity\_alert) | git::https://github.com/michaelbrister/terraform-azurerm-monitor-activity-log-alert.git | v0.1.0 |
| <a name="module_diagnostics"></a> [diagnostics](#module\_diagnostics) | git::https://github.com/michaelbrister/terraform-azurerm-monitor-diagnostic-setting.git | v0.1.0 |
| <a name="module_monitor_metric_alert"></a> [monitor\_metric\_alert](#module\_monitor\_metric\_alert) | git::https://github.com/michaelbrister/terraform-azurerm-monitor-metric-alert.git | v0.1.0 |
| <a name="module_private_endpoint"></a> [private\_endpoint](#module\_private\_endpoint) | git::https://github.com/michaelbrister/terraform-azurerm-private-endpoint.git | v0.1.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_storage_account.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account) | resource |
| [azurerm_storage_container.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container) | resource |
| [azurerm_storage_queue.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_queue) | resource |
| [azurerm_storage_share.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_share) | resource |
| [azurerm_storage_table.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_table) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_access_tier"></a> [access\_tier](#input\_access\_tier) | Optional standard StorageV2 blob access tier. Omit to use the provider default. | `string` | `null` | no |
| <a name="input_account_kind"></a> [account\_kind](#input\_account\_kind) | StorageV2, BlockBlobStorage or FileStorage. | `string` | `"StorageV2"` | no |
| <a name="input_account_replication_type"></a> [account\_replication\_type](#input\_account\_replication\_type) | Storage redundancy option. | `string` | `"LRS"` | no |
| <a name="input_account_tier"></a> [account\_tier](#input\_account\_tier) | Storage performance tier. | `string` | `"Standard"` | no |
| <a name="input_blob_protection"></a> [blob\_protection](#input\_blob\_protection) | Optional blob and container soft delete with independent retention periods. | <pre>object({<br/>    versioning_enabled       = optional(bool, false)<br/>    delete_retention_days    = optional(number, 7)<br/>    container_retention_days = optional(number, 7)<br/>  })</pre> | `null` | no |
| <a name="input_containers"></a> [containers](#input\_containers) | Private blob containers keyed by name. | `map(object({ metadata = optional(map(string), {}) }))` | `{}` | no |
| <a name="input_enable_default_tags"></a> [enable\_default\_tags](#input\_enable\_default\_tags) | When true, merges default CAF-aligned tags (Environment, Workload, ManagedBy) with var.tags. | `bool` | `true` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment identifier used in CAF naming and default tags (e.g., dev, test, stg, prod). | `string` | n/a | yes |
| <a name="input_file_shares"></a> [file\_shares](#input\_file\_shares) | SMB file shares keyed by name with quotas in GiB. | `map(object({ quota_gib = number, metadata = optional(map(string), {}) }))` | `{}` | no |
| <a name="input_identity"></a> [identity](#input\_identity) | Optional account managed identity. | `object({ type = string, identity_ids = optional(set(string), []) })` | `null` | no |
| <a name="input_infrastructure_encryption_enabled"></a> [infrastructure\_encryption\_enabled](#input\_infrastructure\_encryption\_enabled) | Enable a second layer of encryption when creating the account. | `bool` | `false` | no |
| <a name="input_instance"></a> [instance](#input\_instance) | Optional instance suffix for CAF naming when deploying multiple instances (e.g., 001, 01). | `string` | `null` | no |
| <a name="input_is_hns_enabled"></a> [is\_hns\_enabled](#input\_is\_hns\_enabled) | Enable Data Lake Storage Gen2 hierarchical namespaces. | `bool` | `false` | no |
| <a name="input_location"></a> [location](#input\_location) | Location for the storage account. | `string` | n/a | yes |
| <a name="input_location_short"></a> [location\_short](#input\_location\_short) | Optional short Azure region code for CAF naming (e.g., eus, eus2, wus2, weu, neu, uks, cac). Omit to keep names shorter. | `string` | `null` | no |
| <a name="input_monitoring"></a> [monitoring](#input\_monitoring) | Optional metric rules scoped to this resource. Per-rule action groups override the shared list. | <pre>object({<br/>    activity_alerts = optional(map(object({<br/>      enabled          = optional(bool, true)<br/>      operation_name   = string<br/>      status           = optional(string)<br/>      action_group_ids = optional(list(string))<br/>    })), {})<br/>    diagnostics = optional(object({<br/>      workspace_id = string<br/>      services     = map(set(string))<br/>    }))<br/>    enabled          = optional(bool, true)<br/>    instance         = optional(string)<br/>    action_group_ids = optional(list(string), [])<br/>    alerts = optional(map(object({<br/>      metric_name    = string<br/>      aggregation    = optional(string, "Average")<br/>      operator       = optional(string, "GreaterThanOrEqual")<br/>      threshold      = optional(number)<br/>      severity_alias = optional(string)<br/>      dynamic_threshold = optional(object({<br/>        alert_sensitivity        = optional(string, "Medium")<br/>        evaluation_total_count   = optional(number, 4)<br/>        evaluation_failure_count = optional(number, 4)<br/>        ignore_data_before       = optional(string)<br/>      }))<br/>      severity           = optional(number, 2)<br/>      enabled            = optional(bool, true)<br/>      description        = optional(string)<br/>      frequency          = optional(string, "PT1M")<br/>      window_size        = optional(string, "PT5M")<br/>      runbook_url        = optional(string)<br/>      webhook_properties = optional(map(string), {})<br/>      dimensions         = optional(map(object({ operator = optional(string, "Include"), values = list(string) })), {})<br/>      action_group_ids   = optional(list(string))<br/>    })), {})<br/>  })</pre> | `{}` | no |
| <a name="input_name_override"></a> [name\_override](#input\_name\_override) | Optional explicit name using the st CAF prefix. Azure length and character limits still apply. | `string` | `null` | no |
| <a name="input_network_rules"></a> [network\_rules](#input\_network\_rules) | Optional deny-by-default firewall for public endpoint traffic. | <pre>object({<br/>    ip_rules                   = optional(set(string), [])<br/>    virtual_network_subnet_ids = optional(set(string), [])<br/>    bypass                     = optional(set(string), ["None"])<br/>  })</pre> | `null` | no |
| <a name="input_private_dns_zone_ids"></a> [private\_dns\_zone\_ids](#input\_private\_dns\_zone\_ids) | Private DNS zone resource ID per storage subresource. Use blob, dfs, file, queue or table as keys. | `map(string)` | `{}` | no |
| <a name="input_private_endpoint_enabled"></a> [private\_endpoint\_enabled](#input\_private\_endpoint\_enabled) | Create a private endpoint and its private DNS zone group. | `bool` | `false` | no |
| <a name="input_private_endpoint_subnet_id"></a> [private\_endpoint\_subnet\_id](#input\_private\_endpoint\_subnet\_id) | Subnet ID for the private endpoint. Required when enabled. | `string` | `null` | no |
| <a name="input_public_network_access_enabled"></a> [public\_network\_access\_enabled](#input\_public\_network\_access\_enabled) | Allow access through the storage public endpoint. Use network rules to limit sources. | `bool` | `false` | no |
| <a name="input_queues"></a> [queues](#input\_queues) | Storage queues keyed by name. | `map(object({ metadata = optional(map(string), {}) }))` | `{}` | no |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Resource group name for the storage account. | `string` | n/a | yes |
| <a name="input_shared_access_key_enabled"></a> [shared\_access\_key\_enabled](#input\_shared\_access\_key\_enabled) | Permit Shared Key authorization when a client requires it. | `bool` | `false` | no |
| <a name="input_tables"></a> [tables](#input\_tables) | Table names. | `set(string)` | `[]` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Map of resource tags to apply to the resources. Overrides default tags on matching keys. | `map(string)` | `{}` | no |
| <a name="input_workload"></a> [workload](#input\_workload) | Short workload or application name used in CAF naming (st<workload><environment>[<location\_short>][<instance>]). | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_activity_alert_ids"></a> [activity\_alert\_ids](#output\_activity\_alert\_ids) | Activity alert IDs keyed by name or service. |
| <a name="output_container_ids"></a> [container\_ids](#output\_container\_ids) | Container IDs keyed by name or service. |
| <a name="output_diagnostic_setting_ids"></a> [diagnostic\_setting\_ids](#output\_diagnostic\_setting\_ids) | Diagnostic setting IDs keyed by name or service. |
| <a name="output_file_share_ids"></a> [file\_share\_ids](#output\_file\_share\_ids) | File share IDs keyed by name or service. |
| <a name="output_id"></a> [id](#output\_id) | Storage account id. |
| <a name="output_location"></a> [location](#output\_location) | Storage account location. |
| <a name="output_monitor_metric_alert_ids"></a> [monitor\_metric\_alert\_ids](#output\_monitor\_metric\_alert\_ids) | Monitor metric alert IDs keyed by name or service. |
| <a name="output_name"></a> [name](#output\_name) | Storage account name. |
| <a name="output_primary_blob_endpoint"></a> [primary\_blob\_endpoint](#output\_primary\_blob\_endpoint) | Storage account primary blob endpoint. |
| <a name="output_primary_dfs_endpoint"></a> [primary\_dfs\_endpoint](#output\_primary\_dfs\_endpoint) | Storage account primary dfs endpoint. |
| <a name="output_primary_file_endpoint"></a> [primary\_file\_endpoint](#output\_primary\_file\_endpoint) | Storage account primary file endpoint. |
| <a name="output_primary_queue_endpoint"></a> [primary\_queue\_endpoint](#output\_primary\_queue\_endpoint) | Storage account primary queue endpoint. |
| <a name="output_primary_table_endpoint"></a> [primary\_table\_endpoint](#output\_primary\_table\_endpoint) | Storage account primary table endpoint. |
| <a name="output_principal_id"></a> [principal\_id](#output\_principal\_id) | System-assigned identity principal, when configured. |
| <a name="output_private_endpoint_ids"></a> [private\_endpoint\_ids](#output\_private\_endpoint\_ids) | Private endpoint IDs keyed by name or service. |
| <a name="output_queue_ids"></a> [queue\_ids](#output\_queue\_ids) | Queue IDs keyed by name or service. |
| <a name="output_resource_group_name"></a> [resource\_group\_name](#output\_resource\_group\_name) | Storage account resource group name. |
| <a name="output_table_ids"></a> [table\_ids](#output\_table\_ids) | Table IDs keyed by name or service. |
<!-- END_TF_DOCS -->