# Azure Static Website

## Voraussetzungen

### Engineer-System

* Powershell
* `terraform` für Powershell
  * Installation: `winget install Hashicorp.Terraform`
  * Überprüfung: `terraform -version`
* `AzureCLI` für Powershell
  * Installation: `winget install Microsoft.AzureCLI`
  * Überprüfung: `az version`
* `Azure Subscription`
  * In meinem Fall `Azure for Students` mit `Pay-As-You-Go`-Option
  * Login: `az login`
  * Login überprüfen: `az account show --query "{Name:name, State:state}" -o table`

### Benötigte *Azure Resource Provider*

Der Account bzw. das Abonnement benötigt:

* `Microsoft.Storage`
  * Ermöglicht die Bereitstellung des Azure Storage Accounts und der statischen Website.
  * Überprüfung: `az provider show --namespace Microsoft.Storage --query registrationState -o tsv`
* `Microsoft.Cdn`: Ermöglicht die Bereitstellung von Azure Front Door für globale Auslieferung, Caching und Health Probes.
  * Überprüfung: `az provider show --namespace Microsoft.Cdn --query registrationState -o tsv` 

## Deployment / Rollout

Folgende Schritte ausführen:

```powershell

# Terraform initialisieren
terraform init

# Formatierung (optional)
terraform fmt -recursive

# Validierung (optional)
terraform validate

# Storage Account-Namen checken (auf Verfügbarkeit)
az storage account check-name --name stwebsiteiucloud2026

# In welche Regionen man mit der Subscription deployen darf
az policy assignment list `
  --scope "/subscriptions/d1bb1790-c872-41d4-8dbf-c47cd1599a42" `
  --query "[].{Name:displayName, Parameters:parameters}" `
  -o json

# Was Terraform tun würde
terraform plan

# Anwenden
terraform apply

# Zurücksetzen
terraform destroy
```

### Hinweis zur Erreichbarkeit nach Deployment

Nach dem Deployment dauert es bis zu 30 Minuten, bis die Standard-Azure-Front-Door-Meldung verschwindet. Sofern:

```powershell
az afd endpoint show `
  --resource-group rg-website `
  --profile-name afd-iu-website-2026 `
  --endpoint-name afd-iu-website-2026 `
  --query "{provisioningState:provisioningState,deploymentStatus:deploymentStatus,enabledState:enabledState}" `
  --output json
```

Das hier zurückgibt:
```json
{
  "deploymentStatus": "NotStarted",
  "enabledState": "Enabled",
  "provisioningState": "Succeeded"
}
```

sollte das Rollout geklappt haben und man muss ein bisschen warten.

### Prioriäten-Check 

Die Front-Door Origins kann man sich hiermit anschauen:

```powershell
az afd origin list `
  --resource-group rg-website `
  --profile-name afd-iu-website-2026 `
  --origin-group-name og-iu-website `
  --query "[].{Name:name,HostName:hostName,Priority:priority,Weight:weight,Enabled:enabledState}" `
  --output table
```

Sollte folgendes ergeben:
```txt
Name              HostName                                                Priority    Weight    Enabled
----------------  ------------------------------------------------------  ----------  --------  ---------
origin-secondary  stwebsiteiucloud2026-secondary.z1.web.core.windows.net  2           1000      Enabled
origin-primary    stwebsiteiucloud2026.z1.web.core.windows.net            1           1000      Enabled
```

Dabei ist `origin-primary` von höherer Priorität als `origin-secondary`.