param(
  [string]$ResourceGroup = "rg-lab-network",
  [string]$Location      = "westcentralus",
  [string]$VnetName      = "vnet-lab"
)

if (-not (Get-AzVirtualNetwork -Name $VnetName -ResourceGroupName $ResourceGroup -ErrorAction SilentlyContinue)) {
  $public  = New-AzVirtualNetworkSubnetConfig -Name "snet-public"  -AddressPrefix "10.20.1.0/24"
  $private = New-AzVirtualNetworkSubnetConfig -Name "snet-private" -AddressPrefix "10.20.2.0/24" -DefaultOutboundAccess $false
  New-AzVirtualNetwork -Name $VnetName -ResourceGroupName $ResourceGroup -Location $Location `
    -AddressPrefix "10.20.0.0/16" -Subnet $public, $private `
    -Tag @{project="secure-network"; owner="lab"; delete="after-lab"}
} else { Write-Host "$VnetName already exists, skipping" }

(Get-AzVirtualNetwork -Name $VnetName -ResourceGroupName $ResourceGroup).Subnets |
  Select-Object Name, AddressPrefix