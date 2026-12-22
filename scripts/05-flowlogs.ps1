param([string]$ResourceGroup = "rg-lab-network", [string]$Location = "westcentralus")
$ErrorActionPreference = "Stop"
$tags = @{project="secure-network"; owner="lab"; delete="after-lab"}

# 1. Turn on the Azure services we need
foreach ($p in "Microsoft.Insights","Microsoft.Storage") {
  Register-AzResourceProvider -ProviderNamespace $p | Out-Null
  while ((Get-AzResourceProvider -ProviderNamespace $p).RegistrationState -contains "Registering") { Start-Sleep 10 }
}

# 2. Storage account for the logs (reuse it if it exists)
$sa = Get-AzStorageAccount -ResourceGroupName $ResourceGroup | Where-Object StorageAccountName -like "stflowlab*" | Select-Object -First 1
if (-not $sa) {
  $sa = New-AzStorageAccount -ResourceGroupName $ResourceGroup -Name "stflowlab$(Get-Random -Maximum 999999)" -Location $Location `
    -SkuName Standard_LRS -Kind StorageV2 -MinimumTlsVersion TLS1_2 -AllowBlobPublicAccess $false -Tag $tags
}

# 3. Flow log on the VNet, keeping 7 days
$vnet = Get-AzVirtualNetwork -Name vnet-lab -ResourceGroupName $ResourceGroup
New-AzNetworkWatcherFlowLog -Location $Location -Name fl-vnet-lab -TargetResourceId $vnet.Id -StorageId $sa.Id `
  -Enabled $true -EnableRetention $true -RetentionPolicyDays 7 -FormatType Json -FormatVersion 2 -Force |
  Format-List Name, Enabled, ProvisioningState