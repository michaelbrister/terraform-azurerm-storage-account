provider "azurerm" {
  features {}
  storage_use_azuread = true
}

module "storage" {
  source              = "../.."
  workload            = "orders"
  environment         = "dev"
  location            = "eastus"
  resource_group_name = "rg-orders-dev"
  name_override       = var.storage_account_name
}
