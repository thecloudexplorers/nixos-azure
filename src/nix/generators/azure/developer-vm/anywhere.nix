{ inputs, modulesPath, ... }:

{
  # Target configuration for nixos-anywhere: converts an already running
  # (stock) Azure VM into this NixOS developer VM. nixos-anywhere wipes and
  # repartitions the VM's OS disk with disko (see disko.nix) over SSH, so no
  # local build resources are needed - the disk only ever exists in Azure.
  # Unlike configuration.nix, this is not used to build a VHD image.
  imports = [
    inputs.disko.nixosModules.disko
    # Azure runtime bits (waagent, cloud-init, Hyper-V kernel modules, serial
    # console) - the same module the generated image gets via azure-image.nix
    "${toString modulesPath}/virtualisation/azure-common.nix"
    ./disko.nix
    #../../../modules/desktop
    #../../../modules/development
    ../../../modules/system
    ../../../modules/users
  ];
  networking = {
    hostName = "nixos-azure-developer-x";
  };
  system = {
    stateVersion = "26.11";
  };
  # The stock VM must be Gen2 (UEFI): disko creates a GPT with an ESP and
  # systemd-boot installs to it. Note that Azure secure boot only trusts
  # Microsoft-signed bootloaders (custom sbctl/lanzaboote keys cannot be
  # enrolled on Azure), so NixOS cannot boot with secure boot enabled on
  # Azure - keep secure boot disabled on the VM.
  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = false;
  };
}
