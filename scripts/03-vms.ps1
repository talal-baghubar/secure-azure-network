param(
  [string]$ResourceGroup = "rg-lab-network",
  [string]$Location      = "westcentralus",
  [string]$VnetName      = "vnet-lab",
  [string]$Size          = "Standard_B2ats_v2",
  [string]$AdminUser     = "azureuser",
  [string]$KeyFile       = "$HOME\.ssh\azlab_ed25519.pub"
)
$ErrorActionPreference = "Stop"
$tags = @{project="secure-network"; owner="lab"; delete="after-lab"}
$sshKey = (Get-Content $KeyFile -Raw).Trim()
$vnet = Get-AzVirtualNetwork -Name $VnetName -ResourceGroupName $ResourceGroup
# Required by the cmdlet, but password login is disabled, so this random value is never used
$cred = New-Object PSCredential($AdminUser, (ConvertTo-SecureString ([guid]::NewGuid().ToString() + "aA1!") -AsPlainText -Force))

function New-LabVm($name, $subnetName, $withPublicIp) {
  $subnet = $vnet.Subnets | Where-Object Name -eq $subnetName
  $nicArgs = @{ Name="nic-$name"; ResourceGroupName=$ResourceGroup; Location=$Location; SubnetId=$subnet.Id; Tag=$tags }
  if ($withPublicIp) {
    $pip = New-AzPublicIpAddress -Name "pip-$name" -ResourceGroupName $ResourceGroup -Location $Location -Sku Standard -AllocationMethod Static -Tag $tags
    $nicArgs.PublicIpAddressId = $pip.Id
  }
  $nic = New-AzNetworkInterface @nicArgs
  $vm = New-AzVMConfig -VMName $name -VMSize $Size -Tags $tags |
    Set-AzVMOperatingSystem -Linux -ComputerName $name -Credential $cred -DisablePasswordAuthentication |
    Set-AzVMSourceImage -PublisherName Canonical -Offer ubuntu-24_04-lts -Skus server -Version latest |
    Add-AzVMNetworkInterface -Id $nic.Id |
    Set-AzVMOSDisk -CreateOption FromImage -StorageAccountType StandardSSD_LRS -DiskSizeInGB 30 |
    Set-AzVMBootDiagnostic -Disable
  $vm = Add-AzVMSshPublicKey -VM $vm -KeyData $sshKey -Path "/home/$AdminUser/.ssh/authorized_keys"
  New-AzVM -ResourceGroupName $ResourceGroup -Location $Location -VM $vm | Out-Null
  Write-Host "Created $name in $subnetName"
}

if (-not (Get-AzVM -Name vm-web -ResourceGroupName $ResourceGroup -ErrorAction SilentlyContinue)) { New-LabVm "vm-web" "snet-public"  $true  }
if (-not (Get-AzVM -Name vm-app -ResourceGroupName $ResourceGroup -ErrorAction SilentlyContinue)) { New-LabVm "vm-app" "snet-private" $false }

Get-AzVM -ResourceGroupName $ResourceGroup -Status | Select-Object Name, PowerState
Get-AzNetworkInterface -ResourceGroupName $ResourceGroup | Select-Object Name, @{n="PrivateIP";e={$_.IpConfigurations[0].PrivateIpAddress}}