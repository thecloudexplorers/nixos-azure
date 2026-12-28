# Convert a stock Azure VM into NixOS (nixos-anywhere)

Instead of building a VHD image in a pipeline (see [create-images.md](create-images.md)), you can boot a **stock Azure VM** (e.g. Ubuntu 24.04 Gen2) and convert it in place into the NixOS developer VM with [nixos-anywhere](https://github.com/nix-community/nixos-anywhere). nixos-anywhere connects over SSH as root, wipes and repartitions the VM's OS disk using the disko config in this repo, and installs NixOS.

Use this for greenfield deployments when you don't want to run an image build locally or in CI. Note that it needs **no local disk or RAM proportional to the image size**: the target disk only ever exists inside Azure, so a 256 GiB OS disk costs nothing on your laptop.

## Prerequisites

- Nix with flakes, and nixos-anywhere (e.g. `nix run github:nix-community/nixos-anywhere -- --help`)
- PowerShell 7+ with the Az modules (Az.Accounts, Az.Resources, Az.Compute), or the `az` CLI
- An SSH key pair; the public key is installed for root on the stock VM
- This repository checked out; the flake lives in `src/nix`

## 1. Create the stock Azure VM

```powershell
pwsh ./src/powershell/New-AzStockVm.ps1 `
    -TenantId '<tenant-id>' `
    -SubscriptionId '<subscription-id>' `
    -ResourceGroupName '<rg>' `
    -Location 'westeurope' `
    -VmName 'nixos-convert-me' `
    -SshPublicKeyPath ~/.ssh/id_ed25519.pub `
    -OsDiskSizeGB 256
```

The VM is created as **Gen2 (UEFI)** with port 22 open and the OS disk at the requested size. The script also installs your SSH public key for `root`, which nixos-anywhere requires.

Keep **secure boot disabled** (the default with `SecurityType Standard`): Azure secure boot only trusts Microsoft-signed bootloaders, and custom keys (sbctl/lanzaboote, which NixOS uses) cannot be enrolled on Azure. So NixOS on Azure currently always runs with secure boot off - this is true for nixos-anywhere installs and for pipeline-built images alike.

## 2. Convert the VM

From the repository root:

```bash
nix run github:nix-community/nixos-anywhere -- --flake ./src/nix#azureDevVm root@<public-ip>
```

The flake attribute `azureDevVm` (see `src/nix/flake.nix`) points at `src/nix/generators/azure/developer-vm/anywhere.nix`, which reuses the same desktop/development/system/users modules as the image build, adds the Azure runtime module (`virtualisation/azure-common.nix`: waagent, cloud-init, Hyper-V kernel modules, serial console), and partitions the disk via `disko.nix` (512 MiB ESP + ext4 root spanning 100% of the OS disk, systemd-boot on the ESP).

**Warning:** nixos-anywhere wipes the VM's OS disk. Only run it against a throwaway stock VM.

## 3. Log in

After the install the VM reboots into NixOS. Log in as `initialuser` (initial password `ChangeMePlease!` - change it, and add your SSH keys in `src/nix/modules/users/initialuser/default.nix` for the next runs). The desktop is reachable over RDP (xrdp, port 3389) as configured in the plasma module.

## 4. Optionally capture the result as an image

If you want to reuse this converted VM as a template, generalize and capture it in Azure:

```bash
az vm deallocate --resource-group <rg> --name <vm>
az vm generalize --resource-group <rg> --name <vm>
az image create --resource-group <rg> --name nixos-dev-vm --source <vm>
```

Images captured this way are VHDs and can be used with the upload flow in [create-images.md](create-images.md). For reproducible, pipeline-built images, prefer the `nix build .#azureDevVm` route instead.

## Caveats

- **Secure boot:** not achievable for NixOS on Azure today (see above); don't enable trusted launch secure boot on these VMs.
- **Gen2 only:** the disko layout is GPT + ESP with systemd-boot, so the stock VM must be Gen2 (UEFI). For Gen1/BIOS you would need a different disko layout and grub.
