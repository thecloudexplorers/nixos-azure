{ ... }:

{
  # Use the import to add even more split modules into the config
  imports = [
    ../../../modules/desktop # All basic desktop modules
    ../../../modules/development # All development related tools
    ../../../modules/system # All basic system settings
    ../../../modules/users # All required users
  ];
  # Virtual disk size in MiB (128 GiB, as per Standard SSD E10).
  # diskSize only sets the *virtual* size of the image: the raw image is
  # created sparse and the root partition spans the full virtual disk, so a
  # larger diskSize does not increase build memory or disk usage - only the
  # actual system closure is ever written to the image.
  # The generated VHD is converted with subformat=fixed,force_size because
  # Azure only accepts fixed-size VHDs (VHDX is not supported); after upload
  # the managed disk is provisioned and billed at the full 128 GiB.
  # Build RAM usage is independent of diskSize (the bootloader VM gets a
  # fixed 1 GiB and qemu-img streams the VHD conversion). An out-of-memory
  # error can only occur if the Nix store/build directory itself lives on
  # tmpfs (e.g. a NixOS live ISO), where the output VHD lands in RAM.
  virtualisation = {
    diskSize = 128 * 1024;
  };
  # Set a generic started networking hostname.
  networking = {
    # This can be changed for individual hosts later
    # however this is an image to be used for
    # multiple machines. Specific configurations
    # can be applied per *instance* of the image
    hostName = "nixos-azure-developer-x";
  };
  system = {
    stateVersion = "25.05";
  };
  virtualisation = {
    azureImage = {
      # ESP partition size in MiB; only effective when vmGeneration is "v2"
      bootSize = 512;
      # "v1" = BIOS boot (Azure Gen1), "v2" = UEFI boot (Azure Gen2)
      vmGeneration = "v1";
    };
  };
}
