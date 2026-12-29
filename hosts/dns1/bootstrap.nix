{
  lib,
  modulesPath,
  ...
}: {
  # First boot image for dns1: just enough to ssh in, grab the host keys and
  # rekey our secrets, then deploy the real configuration over the top.
  imports = [
    # Global configuration.
    ../common/global/common.nix
    # The same image as the real configuration.
    (modulesPath + "/installer/sd-card/sd-image-aarch64.nix")
  ];

  networking.hostName = "dns1";

  # Plug eth0 into the house LAN and take a DHCP lease, Pi-hole isn't running yet.
  networking.nameservers = lib.mkForce [];

  # Same interface names as the real configuration.
  networking.usePredictableInterfaceNames = false;

  # The sd-image base profile enables ZFS, we only boot off ext4.
  boot.supportedFilesystems.zfs = lib.mkForce false;

  # Don't change this ...
  system.stateVersion = "26.05";
}
