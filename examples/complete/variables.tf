variable "storage_account_name" {
  description = "Globally unique storage account name with the st prefix."
  type        = string
}

variable "subnet_id" {
  description = "Existing private endpoint subnet ID."
  type        = string
}
variable "zone_ids" {
  description = "Private DNS zone IDs for the four services."
  type        = object({ blob = string, queue = string, file = string, table = string })
}
variable "workspace_id" {
  description = "Log Analytics workspace for service logs."
  type        = string
}
variable "action_group_id" {
  description = "Azure Monitor action group ID."
  type        = string
}
