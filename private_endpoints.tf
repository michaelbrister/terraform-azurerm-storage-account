# Each storage service needs its own connection and corresponding private DNS zone.
module "private_endpoint" {
  source   = "git::https://github.com/michaelbrister/terraform-azurerm-private-endpoint.git?ref=v0.1.0"
  for_each = var.private_endpoint_enabled ? var.private_dns_zone_ids : {}

  workload            = "st-${var.workload}-${each.key}"
  environment         = var.environment
  location_short      = var.location_short
  instance            = var.instance
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
  enable_default_tags = var.enable_default_tags

  subnet_id                      = var.private_endpoint_subnet_id
  connection_name                = "psc-${local.name}-${each.key}"
  private_connection_resource_id = azurerm_storage_account.this.id
  subresource_names              = [each.key]
  zone_group_name                = "pdz-group-${each.key}"
  private_dns_zone_ids           = [each.value]
}
