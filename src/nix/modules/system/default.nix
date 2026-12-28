{ pkgs, ... }:

{
  # Define all system level packages to be added
  environment = {
    systemPackages = with pkgs; [
      # Basic IT Ops tooling
      dig
      netcat
      nmap
      openssl
      # Package for secrets management
      microsoft-identity-broker
    ];
  };

  # Load nvme kernel modules to ensure SSD images also work, and use the
  # NVMe I/O timeout Microsoft recommends for Azure remote NVMe disks.
  # pci_hyperv is needed so stage 1 can enumerate the Hyper-V virtual PCI
  # bus that the Azure NVMe controller sits behind.
  boot = {
    initrd = {
      kernelModules = [
        "nvme"
        "nvme_core"
        "pci_hyperv"
      ];
    };
    kernelParams = [
      "nvme_core.io_timeout=240"
    ];
  };

  # Unfree packages are allowed in modules/development/packages.nix
  services = {
    openssh = {
      enable = true;
      ports = [ 22 ];
      openFirewall = true;
    };
    waagent = {
      # Explicitly enabling WAA & cloud-init
      # as also done in the azure-common module.
      enable = true;
    };
    cloud-init = {
      # Allow cloud-init to manage the VM
      # as cloud-init is being favored over
      # the Windos Azure Agent at this time.
      enable = true;
      # Filesystem settings
      btrfs = {
        enable = true;
      };
      ext4 = {
        enable = true;
      };
      xfs = {
        enable = true;
      };
      # Networking related settings
      network = {
        enable = true;
      };
    };
  };
  programs = {
    ssh = {
      startAgent = true;
    };
  };
}
