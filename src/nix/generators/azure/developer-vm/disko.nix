{ ... }:

{
  # Single-disk layout for nixos-anywhere, matching the Gen2 (v2) layout of
  # the generated Azure image: a 512 MiB ESP plus an ext4 root partition
  # spanning the rest of the disk. The root partition always takes 100% of
  # the OS disk, so a 256 GiB Azure OS disk yields a ~256 GiB root
  # partition without that space ever existing on the machine running
  # nixos-anywhere.
  disko.devices.disk.main = {
    type = "disk";
    # Azure presents the VM OS disk as /dev/sda
    device = "/dev/nvme0n1";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          name = "ESP";
          start = "4M";
          size = "4100M";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        root = {
          name = "nixos";
          size = "100%";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
}
