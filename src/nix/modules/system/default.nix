{ lib, pkgs, ... }:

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
      git-credential-manager
      keepassxc
      # Add the following Microsoft packages
      azure-cli
      bicep
      #microsoft-edge
      microsoft-identity-broker
      powershell
      # Nix dev tools
      nixfmt-classic
      nixos-anywhere
      nixos-generators
      nixos-option
    ];
  };

  # Load nvme kernel module to ensure SSD images also work
  boot.initrd.kernelModules = [
    "nvme"
  ];
  nixpkgs = {
    config = {
      allowUnfreePredicate =
        pkg:
        builtins.elem (lib.getName pkg) [
          #"microsoft-edge"
          "microsoft-identity-broker"
          #"vscode"
          #"vscode-with-extensions"
        ];
    };
  };
  services = {
    openssh = {
      enable = true;
      ports = [
        22
        22022
      ];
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
