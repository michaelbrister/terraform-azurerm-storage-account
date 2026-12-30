terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "= 4.81.0"
    }
  }
}

provider "azurerm" {
  features {
    storage {
      data_plane_available = false
    }
  }
  metadata_host                   = "localhost:4577"
  subscription_id                 = "00000000-0000-0000-0000-000000000001"
  client_id                       = "00000000-0000-0000-0000-000000000002"
  tenant_id                       = "00000000-0000-0000-0000-000000000002"
  client_secret                   = "floci-local"
  use_cli                         = false
  resource_provider_registrations = "none"
}

variable "workload" { type = string }
variable "updated" { type = bool }

resource "azurerm_resource_group" "test" {
  name     = "rg-${var.workload}"
  location = "eastus"
}

module "storage" {
  source              = "../under-test"
  workload            = var.workload
  environment         = "test"
  resource_group_name = azurerm_resource_group.test.name
  location            = azurerm_resource_group.test.location
  tags                = { Phase = var.updated ? "updated" : "created" }
}
output "storage_id" {
  value = module.storage.id
}
