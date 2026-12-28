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
    # change during the reboot into KEXEC when doing nixos-anywhere install.
    # Check the id using `lsblk -o NAME,ID-LINK,TYPE,SIZE,MOUNTPOINTS`
    # Double check the id by validating `ls -l /dev/disk/by-id/`
    # TODO: Set the correct drive ID. Use ID instead of NAME as that might
    device = "/dev/disk/by-id/nvme-eui.00xxxxxxxxxxxxx";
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
            # The by-partlabel symlink can appear after disko tries to use it
            # https://github.com/nix-community/disko/issues/739
            preCreateHook = "sleep 3";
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
            # The by-partlabel symlink can appear after disko tries to use it
            # https://github.com/nix-community/disko/issues/739
            preCreateHook = "sleep 3";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
}
