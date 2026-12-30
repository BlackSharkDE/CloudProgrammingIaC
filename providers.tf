# =============================================================================
# Datei       : providers.tf
# Beschreibung: Definition der Terraform-Version und des AzureRM-Providers.
# =============================================================================

# -----------------------------------------------------------------------------
# Terraform-Konfiguration
# -----------------------------------------------------------------------------

# Legt die erforderliche Terraform-Version und die benötigten Provider fest
terraform {

  # Mindestversion von Terraform
  required_version = ">= 1.5.0"

  # Definition des AzureRM-Providers (ermöglicht die Verwaltung von Azure-Ressourcen über Terraform)
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

# -----------------------------------------------------------------------------
# Azure Provider
# -----------------------------------------------------------------------------
# Konfiguriert die Verbindung zwischen Terraform und Microsoft Azure.
#
# Die Authentifizierung erfolgt lokal über die Azure CLI.
# Voraussetzung ist eine vorherige Anmeldung mit:
# az login

provider "azurerm" {
  features {}
}