# =============================================================================
# Datei       : variables.tf
# Beschreibung: Definition zentraler und anpassbarer Projektvariablen.
# =============================================================================

# -----------------------------------------------------------------------------
# Allgemeine Projektkonfiguration
# -----------------------------------------------------------------------------

# Name der Azure Resource Group ; In dieser Gruppe werden alle Projektressourcen zusammengefasst
variable "resource_group_name" {
  description = "Name der Azure Resource Group."
  type        = string
  default     = "rg-website"
}

# Azure-Region, in der die Resource Group und die unterstützten Ressourcen angelegt werden
variable "location" {
  description = "Azure-Region für die Bereitstellung."
  type        = string
  default     = "Sweden Central"
}

# -----------------------------------------------------------------------------
# Storage Account Konfiguration
# -----------------------------------------------------------------------------

# Global eindeutiger Name des Azure Storage Accounts.
variable "storage_account_name" {
  description = "Global eindeutiger Name des Azure Storage Accounts."
  type        = string

  # Azure erlaubt 3 bis 24 Zeichen, ausschließlich Kleinbuchstaben
  # und Zahlen. Der Name muss außerdem global eindeutig sein.
  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Der Storage-Account-Name muss 3 bis 24 Zeichen lang sein und darf nur Kleinbuchstaben und Zahlen enthalten."
  }
}

# -----------------------------------------------------------------------------
# Website Konfiguration
# -----------------------------------------------------------------------------

# Name der HTML-Datei, die beim Aufruf der Website standardmäßig ausgeliefert wird
variable "index_document" {
  description = "Name der Startseite der statischen Website."
  type        = string
  default     = "index.html"
}

# Name der HTML-Datei, die bei einem nicht gefundenen Inhalt angezeigt wird.
variable "error_404_document" {
  description = "Name der Fehlerseite für HTTP 404."
  type        = string
  default     = "404.html"
}