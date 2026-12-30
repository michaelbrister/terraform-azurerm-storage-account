variables {
  workload            = "Order-API"
  environment         = "dev"
  location            = "eastus"
  resource_group_name = "rg-orders-dev"
}
run "default_name" {
  command = plan
  assert {
    condition     = local.name == "storderapidev" && local.tags.ManagedBy == "Terraform"
    error_message = "Expected a compact storage name and default tags."
  }
}
run "override" {
  command = plan
  variables {
    name_override       = "STcustom01"
    enable_default_tags = false
    tags                = { owner = "team" }
  }
  assert {
    condition     = local.name == "stcustom01" && length(local.tags) == 1
    error_message = "Check tag and name overrides."
  }
}
run "invalid_name" {
  command = plan
  variables { name_override = "st-account" }
  expect_failures = [var.name_override]
}
run "long_name" {
  command = plan
  variables { workload = "verylongworkloadname123456789" }
  expect_failures = [var.name_override]
}
run "invalid_tier" {
  command = plan
  variables { account_kind = "FileStorage" }
  expect_failures = [var.account_tier]
}
run "premium_replication" {
  command = plan
  variables {
    account_tier             = "Premium"
    account_replication_type = "GRS"
  }
  expect_failures = [var.account_replication_type]
}
run "hns_with_versioning" {
  command = plan
  variables {
    is_hns_enabled  = true
    blob_protection = { versioning_enabled = true }
  }
  expect_failures = [var.blob_protection]
}
run "missing_private_inputs" {
  command = plan
  variables { private_endpoint_enabled = true }
  expect_failures = [var.private_endpoint_subnet_id, var.private_dns_zone_ids]
}
run "invalid_container" {
  command = plan
  variables { containers = { "bad--name" = {} } }
  expect_failures = [var.containers]
}
run "file_only" {
  command = plan
  variables {
    account_tier = "Premium"
    account_kind = "FileStorage"
    queues       = { incoming = {} }
  }
  expect_failures = [var.queues]
}
run "invalid_table" {
  command = plan
  variables { tables = ["bad-table"] }
  expect_failures = [var.tables]
}
run "invalid_quota" {
  command = plan
  variables { file_shares = { reports = { quota_gib = 0 } } }
  expect_failures = [var.file_shares]
}
run "invalid_diagnostic_category" {
  command = plan
  variables { monitoring = { diagnostics = { workspace_id = "unused", services = { blob = ["Unknown"] } } } }
  expect_failures = [var.monitoring]
}
