resource "azurerm_storage_queue" "this" {
  for_each           = var.queues
  name               = each.key
  storage_account_id = azurerm_storage_account.this.id
  metadata           = each.value.metadata
}
