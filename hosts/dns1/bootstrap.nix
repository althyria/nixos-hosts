{
  lib,
  modulesPath,
  ...
}: {
  # First boot image for dns1: just enough to ssh in, grab the host keys and
  # rekey our secrets, then deploy the real configuration over the top.
  imports = [
    # Shared configuration
    ../common/global/common.nix
    # The same image as the real configuration.
    (modulesPath + "/installer/sd-card/sd-image-aarch64.nix")
  ];

  networking.hostName = "dns1";

  # Plug eth0 into the house LAN and take a DHCP lease, Pi-hole isn't running yet.
  networking.nameservers = lib.mkForce [];

  # Same interface names as the real configuration.
  networking.usePredictableInterfaceNames = false;

  # The image enables ZFS, but we only boot off ext4.
  boot.supportedFilesystems.zfs = lib.mkForce false;

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
