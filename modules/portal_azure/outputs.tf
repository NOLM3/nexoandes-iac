output "portal_url" {
  description = "URL del Portal por la IP pública."
  value       = "http://${azurerm_public_ip.this.ip_address}/api/check"
}

output "resource_group_name" {
  description = "Grupo de recursos de la definición Azure."
  value       = azurerm_resource_group.this.name
}
