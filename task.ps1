$location = "DenmarkEast"
$resourceGroupName = "mate-azure-task-11"
$networkSecurityGroupName = "defaultnsg"
$virtualNetworkName = "vnet"
$subnetName = "default"
$vnetAddressPrefix = "10.0.0.0/16"
$subnetAddressPrefix = "10.0.0.0/24"
$sshKeyName = "linuxboxsshkey"
$sshKeyPublicKey = Get-Content "$env:USERPROFILE\.ssh\azure_task2.pub" -Raw
$vmName = "matebox"
$vmImage = "Ubuntu2204"
$vmSize = "Standard_B1s"
$availabilitySetName = "mateavalset"

Write-Host "Creating resource group..."
New-AzResourceGroup -Name $resourceGroupName -Location $location -ErrorAction Stop

Write-Host "Creating NSG..."
$nsgRuleSSH = New-AzNetworkSecurityRuleConfig -Name SSH -Protocol Tcp -Direction Inbound -Priority 1001 -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix * -DestinationPortRange 22 -Access Allow
$nsgRuleHTTP = New-AzNetworkSecurityRuleConfig -Name HTTP -Protocol Tcp -Direction Inbound -Priority 1002 -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix * -DestinationPortRange 8080 -Access Allow
New-AzNetworkSecurityGroup -Name $networkSecurityGroupName -ResourceGroupName $resourceGroupName -Location $location -SecurityRules $nsgRuleSSH,$nsgRuleHTTP -ErrorAction Stop

Write-Host "Creating VNet..."
$subnet = New-AzVirtualNetworkSubnetConfig -Name $subnetName -AddressPrefix $subnetAddressPrefix
New-AzVirtualNetwork -Name $virtualNetworkName -ResourceGroupName $resourceGroupName -Location $location -AddressPrefix $vnetAddressPrefix -Subnet $subnet -ErrorAction Stop

Write-Host "Creating SSH key..."
New-AzSshKey -Name $sshKeyName -ResourceGroupName $resourceGroupName -PublicKey $sshKeyPublicKey -ErrorAction Stop

Write-Host "Creating Availability Set..."
New-AzAvailabilitySet -ResourceGroupName $resourceGroupName -Name $availabilitySetName -Location $location -PlatformFaultDomainCount 2 -PlatformUpdateDomainCount 5 -Sku Aligned -ErrorAction Stop

$adminUsername = "azureuser"
$temporaryPassword = ConvertTo-SecureString "$([guid]::NewGuid().ToString())Aa1!" -AsPlainText -Force
$credential = [System.Management.Automation.PSCredential]::new($adminUsername, $temporaryPassword)

for ($i = 1; $i -le 2; $i++) {
    $currentVmName = "$vmName-$i"
    Write-Host "Creating $currentVmName..."
    New-AzVM -ResourceGroupName $resourceGroupName -Name $currentVmName -Location $location -Image $vmImage -Size $vmSize -SubnetName $subnetName -VirtualNetworkName $virtualNetworkName -SecurityGroupName $networkSecurityGroupName -SshKeyName $sshKeyName -AvailabilitySetName $availabilitySetName -Credential $credential -ErrorAction Stop
}

Write-Host "Both VMs deployed successfully into the Availability Set."

