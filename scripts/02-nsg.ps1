param(
  [string]$ResourceGroup = "rg-lab-network",
  [string]$Location      = "westcentralus",
  [string]$VnetName      = "vnet-lab"
)
$tags = @{project="secure-network"; owner="lab"; delete="after-lab"}

$pub = @(
  New-AzNetworkSecurityRuleConfig -Name "Allow-HTTP-Internet-In" -Priority 100 -Direction Inbound -Access Allow -Protocol Tcp `
    -SourceAddressPrefix Internet -SourcePortRange * -DestinationAddressPrefix "10.20.1.0/24" -DestinationPortRange 80
  New-AzNetworkSecurityRuleConfig -Name "Deny-All-In" -Priority 4000 -Direction Inbound -Access Deny -Protocol * `
    -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix * -DestinationPortRange *
)
$priv = @(
  New-AzNetworkSecurityRuleConfig -Name "Allow-App-From-Web" -Priority 100 -Direction Inbound -Access Allow -Protocol Tcp `
    -SourceAddressPrefix "10.20.1.0/24" -SourcePortRange * -DestinationAddressPrefix "10.20.2.0/24" -DestinationPortRange 8080
  New-AzNetworkSecurityRuleConfig -Name "Deny-All-In" -Priority 4000 -Direction Inbound -Access Deny -Protocol * `
    -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix * -DestinationPortRange *
  New-AzNetworkSecurityRuleConfig -Name "Deny-Internet-Out" -Priority 4000 -Direction Outbound -Access Deny -Protocol * `
    -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix Internet -DestinationPortRange *
)
$nsgPub  = New-AzNetworkSecurityGroup -Name "nsg-public"  -ResourceGroupName $ResourceGroup -Location $Location -SecurityRules $pub  -Tag $tags
$nsgPriv = New-AzNetworkSecurityGroup -Name "nsg-private" -ResourceGroupName $ResourceGroup -Location $Location -SecurityRules $priv -Tag $tags

$vnet = Get-AzVirtualNetwork -Name $VnetName -ResourceGroupName $ResourceGroup
Set-AzVirtualNetworkSubnetConfig -VirtualNetwork $vnet -Name "snet-public"  -AddressPrefix "10.20.1.0/24" -NetworkSecurityGroup $nsgPub  -DefaultOutboundAccess $false | Out-Null
Set-AzVirtualNetworkSubnetConfig -VirtualNetwork $vnet -Name "snet-private" -AddressPrefix "10.20.2.0/24" -NetworkSecurityGroup $nsgPriv -DefaultOutboundAccess $false | Out-Null
$vnet | Set-AzVirtualNetwork | Out-Null

(Get-AzVirtualNetwork -Name $VnetName -ResourceGroupName $ResourceGroup).Subnets |
  Select-Object Name, DefaultOutboundAccess, @{n="NSG";e={ $_.NetworkSecurityGroup.Id.Split("/")[-1] }}