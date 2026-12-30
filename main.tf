# =============================================================================
# Datei       : main.tf
# Beschreibung: Definition der Azure-Ressourcen für das statische Website-
#               Hosting einschließlich geo-redundanter Speicherung.
# =============================================================================

# -----------------------------------------------------------------------------
# 1. Azure Resource Group
# -----------------------------------------------------------------------------
# Die Resource Group dient als logischer Container für alle Ressourcen
# dieses Projekts. Sie erleichtert Verwaltung und spätere Bereinigung.

resource "azurerm_resource_group" "website" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    project     = "static-website"
    environment = "portfolio"
    managed_by  = "terraform"
  }
}

# -----------------------------------------------------------------------------
# 2. Azure Storage Account
# -----------------------------------------------------------------------------
# Der Storage Account stellt den Speicher für die Website bereit.
#
# - StorageV2 unterstützt Static Website Hosting.
# - Standard ist die gewählte Leistungsklasse.
# - RAGRS (Read-Access Geo-Redundant Storage) repliziert Daten zusätzlich
#   in eine geografisch getrennte Azure-Region und ermöglicht Lesezugriff
#   auf die sekundäre Replik.
# - HTTPS und TLS 1.2 werden für die sichere Datenübertragung vorausgesetzt.

resource "azurerm_storage_account" "website" {
  name                = var.storage_account_name
  resource_group_name = azurerm_resource_group.website.name
  location            = azurerm_resource_group.website.location

  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = "RAGRS"

  https_traffic_only_enabled = true
  min_tls_version            = "TLS1_2"

  allow_nested_items_to_be_public = false
  local_user_enabled              = false

  tags = {
    project     = "static-website"
    environment = "portfolio"
    managed_by  = "terraform"
  }
}

# -----------------------------------------------------------------------------
# 3. Azure Static Website Hosting
# -----------------------------------------------------------------------------
# Aktiviert die Static-Website-Funktion des Storage Accounts.
#
# Azure legt dabei automatisch den speziellen Container "$web" an.
# Dieser Container dient zur Bereitstellung der öffentlichen Website-Dateien.
#
# - index.html wird als Startseite verwendet.
# - 404.html wird bei nicht vorhandenen Seiten angezeigt.

resource "azurerm_storage_account_static_website" "website" {
  storage_account_id = azurerm_storage_account.website.id

  index_document     = var.index_document
  error_404_document = var.error_404_document
}

# -----------------------------------------------------------------------------
# 4. Zugriff auf den $web-Container
# -----------------------------------------------------------------------------
# Der Static-Website-Dienst erstellt den Container "$web" automatisch.
# Dessen Ressourcen-ID auslesen, damit Terraform die Website-Dateien anschließend
# gezielt dort hochladen kann.

data "azurerm_storage_container" "website" {
  name               = "$web"
  storage_account_id = azurerm_storage_account.website.id

  depends_on = [
    azurerm_storage_account_static_website.website
  ]
}

# -----------------------------------------------------------------------------
# 5. Upload der Startseite
# -----------------------------------------------------------------------------
# Lädt die lokale index.html in den "$web"-Container hoch.
# Der Content-Type stellt sicher, dass Azure die Datei als HTML ausliefert.

resource "azurerm_storage_blob" "index" {
  name                 = var.index_document
  storage_container_id = data.azurerm_storage_container.website.id

  type         = "Block"
  source       = "${path.module}/website/${var.index_document}"
  content_type = "text/html"
}

# -----------------------------------------------------------------------------
# 6. Upload der Fehlerseite
# -----------------------------------------------------------------------------
# Lädt die lokale 404.html ebenfalls in den "$web"-Container hoch.
# Azure wird diese Datei bei nicht gefundenen Seiten ausliefern.

resource "azurerm_storage_blob" "error_404" {
  name                 = var.error_404_document
  storage_container_id = data.azurerm_storage_container.website.id

  type         = "Block"
  source       = "${path.module}/website/${var.error_404_document}"
  content_type = "text/html"
}