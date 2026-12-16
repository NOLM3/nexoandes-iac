output "azure_portal_url" {
  description = "Dirección prevista del Portal en Azure (solo si se desplegara)."
  value       = module.portal_azure.portal_url
}
