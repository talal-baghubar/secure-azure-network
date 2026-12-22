param([string]$ResourceGroup = "rg-lab-network")
$ErrorActionPreference = "Stop"

$targets = @(
  @{ Nsg = "nsg-public";  Dest = "10.20.1.0/24" },
  @{ Nsg = "nsg-private"; Dest = "10.20.2.0/24" }
)
foreach ($t in $targets) {
  $nsg = Get-AzNetworkSecurityGroup -Name $t.Nsg -ResourceGroupName $ResourceGroup
  if (-not ($nsg.SecurityRules | Where-Object Name -eq "Allow-Bastion-SSH")) {
    $nsg | Add-AzNetworkSecurityRuleConfig -Name "Allow-Bastion-SSH" -Priority 110 -Direction Inbound -Access Allow `
      -Protocol Tcp -SourceAddressPrefix "168.63.129.16" -SourcePortRange * `
      -DestinationAddressPrefix $t.Dest -DestinationPortRange 22 | Set-AzNetworkSecurityGroup | Out-Null
    Write-Host "Added Allow-Bastion-SSH to $($t.Nsg)"
  } else { Write-Host "$($t.Nsg) already has the rule" }
}
Get-AzNetworkSecurityGroup -ResourceGroupName $ResourceGroup | ForEach-Object {
  $n = $_.Name; $_.SecurityRules | Select-Object @{n="NSG";e={$n}}, Name, Priority, Access, SourceAddressPrefix, DestinationPortRange
}