# =============================================================================
# Datei       : outputs.tf
# Beschreibung: Ausgabe wichtiger Informationen nach der Bereitstellung.
# =============================================================================

# -----------------------------------------------------------------------------
# Resource Group
# -----------------------------------------------------------------------------
# Gibt den Namen der erstellten Resource Group aus.

output "resource_group_name" {
  description = "Name der Azure Resource Group."
  value       = azurerm_resource_group.website.name
}

# -----------------------------------------------------------------------------
# Storage Account
# -----------------------------------------------------------------------------
# Gibt den Namen des Storage Accounts aus.

output "storage_account_name" {
  description = "Name des Azure Storage Accounts."
  value       = azurerm_storage_account.website.name
}

# -----------------------------------------------------------------------------
# Primärer Website-Endpunkt
# -----------------------------------------------------------------------------
# Öffentliche Adresse der statischen Website in der primären Azure-Region.

output "primary_website_endpoint" {
  description = "Primärer Endpunkt der statischen Website."
  value       = azurerm_storage_account.website.primary_web_endpoint
}

# -----------------------------------------------------------------------------
# Sekundärer Website-Endpunkt
# -----------------------------------------------------------------------------
# Lese-Endpunkt der geografisch replizierten Website-Daten.
# Dieser kann später als sekundärer Origin für Azure Front Door dienen.

output "secondary_website_endpoint" {
  description = "Sekundärer Website-Endpunkt der geo-redundanten Speicherung."
  value       = azurerm_storage_account.website.secondary_web_endpoint
}

# -----------------------------------------------------------------------------
# Azure Front Door
# -----------------------------------------------------------------------------
# Öffentliche HTTPS-Adresse der Website über Azure Front Door.

output "frontdoor_endpoint" {
  description = "Öffentliche HTTPS-Adresse der statischen Website über Azure Front Door."
  value       = "https://${azurerm_cdn_frontdoor_endpoint.website.host_name}"
}