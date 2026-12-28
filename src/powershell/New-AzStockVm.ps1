<#
.SYNOPSIS
Create a stock Azure VM (Ubuntu, Gen2) to be converted into NixOS with nixos-anywhere.

.DESCRIPTION
Creates the resource group (if missing) and a Gen2 Ubuntu VM with port 22 open,
then uses a VM run command to install an SSH public key for both the admin user
and root (root key login is required by nixos-anywhere). The OS disk size is
configurable (e.g. 256 GB); that space only ever exists in Azure, never on the
machine running this script or nixos-anywhere.

See docs/nixos-anywhere.md for the full flow.

.REQUIREMENTS
- PowerShell 7+ recommended
- Az PowerShell modules: Az.Accounts, Az.Resources, Az.Compute
- An SSH public key file (e.g. ~/.ssh/id_ed25519.pub)
- Network connectivity to Azure endpoints

.NOTES
Author : Mike Beerman
Version: 1.0
#>

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    # ===== Azure context =====
    [Parameter(Mandatory)][string]$TenantId,
    [Parameter(Mandatory)][string]$SubscriptionId,

    # ===== Resource group / VM =====
    [Parameter(Mandatory)][string]$ResourceGroupName,
    [Parameter(Mandatory)][string]$Location,
    [Parameter(Mandatory)][string]$VmName,
    [Parameter()][string]$AdminUsername = 'azureuser',
    [Parameter(Mandatory)][ValidateScript({ Test-Path $_ })][string]$SshPublicKeyPath,

    # ===== VM sizing =====
    # Stock Ubuntu 24.04 LTS Gen2 image; the disko layout in the flake is
    # GPT + ESP, so the VM must be Gen2 (UEFI). Keep secure boot disabled:
    # Azure only trusts Microsoft-signed bootloaders for secure boot, which
    # NixOS does not provide.
    [Parameter()][string]$Image = 'Canonical:0001-com-ubuntu-server-noble:24_04-lts-gen2:latest',
    [Parameter()][string]$VmSize = 'Standard_D2s_v5',
    [Parameter()][int]$OsDiskSizeGB = 128
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Connect-AzureContext {
    $ctx = Get-AzContext -ErrorAction SilentlyContinue
    if (-not $ctx) {
        Connect-AzAccount -Tenant $TenantId | Out-Null
    }
    Set-AzContext -Tenant $TenantId -Subscription $SubscriptionId | Out-Null
}

function Initialize-ResourceGroup {
    $rg = Get-AzResourceGroup -Name $ResourceGroupName -ErrorAction SilentlyContinue
    if (-not $rg) {
        if ($PSCmdlet.ShouldProcess("ResourceGroup/$ResourceGroupName", "Create in $Location")) {
            Write-Host "Creating resource group '$ResourceGroupName' in $Location..."
            New-AzResourceGroup -Name $ResourceGroupName -Location $Location | Out-Null
        }
    } else {
        Write-Host "Resource group '$ResourceGroupName' already exists."
    }
}

function New-StockVm {
    $cred = New-Object System.Management.Automation.PSCredential(
        $AdminUsername, (New-Object System.Security.SecureString))
    if ($PSCmdlet.ShouldProcess($VmName, "Create Gen2 Ubuntu VM (OS disk $OsDiskSizeGB GB)")) {
        Write-Host "Creating VM '$VmName' ($VmSize, image $Image, OS disk $OsDiskSizeGB GB)..."
        $vmParams = @{
            ResourceGroupName = $ResourceGroupName
            Location          = $Location
            Name              = $VmName
            Image             = $Image
            Size              = $VmSize
            OsDiskSizeGB      = $OsDiskSizeGB
            HyperVGeneration  = 'V2'
            SecurityType      = 'Standard' # secure boot stays disabled
            OpenPorts         = @(22)
            Credential        = $cred
        }
        New-AzVm @vmParams | Out-Null
    }
}

function Enable-RootSshKey {
    # nixos-anywhere connects as root over SSH; stock Azure images only have
    # the admin user's key, so add the key for root too via the VM agent.
    $pubKey = (Get-Content -Raw $SshPublicKeyPath).Trim()
    $script = @"
mkdir -p /home/$AdminUsername/.ssh /root/.ssh
echo '$pubKey' >> /home/$AdminUsername/.ssh/authorized_keys
echo '$pubKey' >> /root/.ssh/authorized_keys
chown -R $AdminUsername:$AdminUsername /home/$AdminUsername/.ssh
chmod 700 /root/.ssh /home/$AdminUsername/.ssh
chmod 600 /root/.ssh/authorized_keys /home/$AdminUsername/.ssh/authorized_keys
sed -i -E 's/^#?PermitRootLogin.*/PermitRootLogin prohibit-password/' /etc/ssh/sshd_config
systemctl restart ssh
"@
    Write-Host 'Installing SSH key for admin user and root...'
    $runParams = @{
        ResourceGroupName = $ResourceGroupName
        VMName            = $VmName
        CommandId         = 'RunShellScript'
        ScriptString      = $script
    }
    Invoke-AzVMRunCommand @runParams | Out-Null
}

function Get-VmPublicIp {
    $ip = Get-AzPublicIpAddress -ResourceGroupName $ResourceGroupName |
    Where-Object { $_.IpConfiguration -and $_.IpConfiguration.Id -like "*/networkInterfaces/*" } |
    Select-Object -First 1 -ExpandProperty IpAddress
    return $ip
}

try {
    Connect-AzureContext
    Initialize-ResourceGroup
    New-StockVm
    Enable-RootSshKey
    $publicIp = Get-VmPublicIp
    Write-Host "Stock VM '$VmName' is ready."
    Write-Host "Convert it into NixOS with: nixos-anywhere --flake ./src/nix#azureDevVm root@$publicIp"
} catch {
    Write-Host $_.Exception.Message
    throw
}
