# =============================================================================
# Datei       : frontdoor.tf
# Beschreibung: Konfiguration von Azure Front Door
# =============================================================================

# ============================================================
# Azure Front Door Standard
# ============================================================
# Diese Ressourcen stellen den globalen HTTPS-Einstiegspunkt
# für die statische Website bereit.
#
# Die Origin Group enthält zwei Ziele:
#   1. Primärer Static-Website-Endpunkt des Storage Accounts
#   2. Sekundärer Static-Website-Endpunkt (RA-GRS-Replikat)
#
# Front Door prüft beide Origins regelmäßig über Health Probes.
# Bei Ausfall des primären Origins kann der sekundäre Origin
# den Website-Traffic übernehmen.
# ============================================================

# ------------------------------------------------------------
# 1. Front-Door-Profil
# ------------------------------------------------------------
# Das Profil ist die übergeordnete Front-Door-Ressource.
# Standard_AzureFrontDoor bietet globale Verteilung,
# HTTPS und Caching.
#
# Das Profil selbst benötigt keine regionale Standortangabe,
# da Azure Front Door ein globaler Dienst ist.

resource "azurerm_cdn_frontdoor_profile" "website" {
  name                = "afd-iu-website-2026"
  resource_group_name = azurerm_resource_group.website.name
  sku_name            = "Standard_AzureFrontDoor"

  tags = {
    project     = "static-website"
    environment = "portfolio"
    managed_by  = "terraform"
  }
}

# ------------------------------------------------------------
# 2. Front-Door-Endpoint
# ------------------------------------------------------------
# Der Endpoint stellt die öffentliche Adresse der Website
# unter der Azure-Front-Door-Domain bereit.
#
# Azure stellt dafür automatisch ein verwaltetes TLS-Zertifikat
# zur Verfügung.

resource "azurerm_cdn_frontdoor_endpoint" "website" {
  name                     = "afd-iu-website-2026"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.website.id

  tags = {
    project     = "static-website"
    environment = "portfolio"
    managed_by  = "terraform"
  }
}

# ------------------------------------------------------------
# 3. Origin Group
# ------------------------------------------------------------
# Die Origin Group fasst die beiden Storage-Website-Endpunkte
# zusammen.
#
# Die Health Probes überprüfen regelmäßig, ob die Origins
# erreichbar sind.
#
# Das Load-Balancing-Verhalten berücksichtigt die konfigurierten
# Prioritäten der einzelnen Origins.

resource "azurerm_cdn_frontdoor_origin_group" "website" {
  name                     = "og-iu-website"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.website.id

  # Keine Session Affinity:
  # Anfragen sollen nicht dauerhaft an einen bestimmten Origin
  # gebunden werden. Dadurch bleibt der Failover flexibel.
  session_affinity_enabled = false

  # Zeit bis zur erneuten Berücksichtigung eines wieder
  # funktionsfähigen Origins.
  restore_traffic_time_to_healed_or_new_endpoint_in_minutes = 5

  # Health Probe:
  # Front Door ruft regelmäßig die Startseite des Origins auf.
  # HTTP 200 signalisiert einen erfolgreichen Probe-Aufruf.
  health_probe {
    protocol            = "Https"
    request_type        = "GET"
    path                = "/"
    interval_in_seconds = 100
  }

  # Konfiguration zur Bewertung der Origin-Erreichbarkeit.
  load_balancing {
    sample_size                        = 4
    successful_samples_required        = 3
    additional_latency_in_milliseconds = 0
  }
}

# ------------------------------------------------------------
# 4. Primärer Origin
# ------------------------------------------------------------
# Der primäre Origin verweist auf den primären Static-Website-
# Endpunkt des RA-GRS-Storage-Accounts.
#
# Priorität 1 bedeutet, dass Front Door diesen Origin bevorzugt,
# solange er als gesund erkannt wird.
#
# Wichtig:
# host_name und origin_host_header verwenden denselben Hostnamen.
# Dadurch wird die Anfrage mit dem von Azure Storage erwarteten
# Host-Header an den Static-Website-Endpunkt weitergeleitet.

resource "azurerm_cdn_frontdoor_origin" "primary" {
  name                          = "origin-primary"
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.website.id

  enabled = true

  host_name          = azurerm_storage_account.website.primary_web_host
  origin_host_header = azurerm_storage_account.website.primary_web_host

  http_port  = 80
  https_port = 443

  # Priorität 1 = bevorzugter Origin.
  priority = 1

  # Gewicht ist bei der Prioritätssteuerung nachrangig.
  weight = 1000

  # Zertifikatsprüfung für die HTTPS-Verbindung zum Origin.
  certificate_name_check_enabled = true
}

# ------------------------------------------------------------
# 5. Sekundärer Origin
# ------------------------------------------------------------
# Der sekundäre Origin verwendet den replizierten Static-
# Website-Endpunkt des RA-GRS-Storage-Accounts.
#
# Er besitzt Priorität 2 und wird damit erst verwendet, wenn
# der primäre Origin als nicht gesund erkannt wird.
#
# Der sekundäre Endpunkt ist ein lesender Zugriff auf die
# georeplizierten Daten.

resource "azurerm_cdn_frontdoor_origin" "secondary" {
  name                          = "origin-secondary"
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.website.id

  enabled = true

  host_name          = azurerm_storage_account.website.secondary_web_host
  origin_host_header = azurerm_storage_account.website.secondary_web_host

  http_port  = 80
  https_port = 443

  # Priorität 2 = Failover-Ziel.
  priority = 2

  weight = 1000

  certificate_name_check_enabled = true
}

# ------------------------------------------------------------
# 6. Routing Rule
# ------------------------------------------------------------
# Die Route verbindet den öffentlichen Front-Door-Endpoint
# mit der Origin Group.
#
# Alle Pfade (/*) werden an die Website weitergeleitet.
# HTTP-Anfragen werden automatisch auf HTTPS umgeleitet.
#
# Der Cache-Block aktiviert Edge-Caching und Komprimierung.

resource "azurerm_cdn_frontdoor_route" "website" {
  name                          = "route-iu-website"
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.website.id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.website.id

  # Beide Origins gehören explizit zu dieser Route.
  cdn_frontdoor_origin_ids = [
    azurerm_cdn_frontdoor_origin.primary.id,
    azurerm_cdn_frontdoor_origin.secondary.id
  ]

  enabled = true

  # HTTP und HTTPS werden angenommen.
  supported_protocols = ["Http", "Https"]

  # Weiterleitung vom Front Door zum Storage Origin erfolgt
  # ausschließlich über HTTPS.
  forwarding_protocol = "HttpsOnly"

  # HTTP wird auf HTTPS umgeleitet.
  https_redirect_enabled = true

  # Alle Website-Ressourcen werden über diese Route bedient.
  patterns_to_match = ["/*"]

  # Die automatisch erzeugte Azure-Front-Door-Domain wird
  # für diese Route aktiviert.
  link_to_default_domain = true

  # Edge-Caching:
  # Query-Strings werden bei der Cache-Schlüsselbildung ignoriert.
  # Komprimierung wird für die angegebenen Inhaltstypen aktiviert.
  cache {
    query_string_caching_behavior = "IgnoreQueryString"

    compression_enabled = true

    content_types_to_compress = [
      "text/html",
      "text/css",
      "text/javascript",
      "application/javascript",
      "application/json",
      "application/xml",
      "image/svg+xml"
    ]
  }
}