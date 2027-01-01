{
  lib,
  modulesPath,
  ...
}: {
  imports = [
    # Network
    ./network.nix
    # Services
    ./services/wireguard.nix
    ./services/firewall.nix
    ./services/nftables.nix
    ./services/shaping.nix
    ./services/unbound.nix
    ./services/sinkhole.nix
    ./services/profile.nix
    # Secrets
    ./secrets
    # Generic aarch64 image, boots the Pi 4 through U-Boot.
    # Built natively under qemu-user so we hit the binary cache.
    (modulesPath + "/installer/sd-card/sd-image-aarch64.nix")
    # No hardware scan, the image mounts by label.
  ];

  # Boot with extlinux.
  boot = {
    loader = {
      grub.enable = false;
      generic-extlinux-compatible.enable = true;
    };
    # The image enables ZFS, but we only boot off ext4.
    supportedFilesystems.zfs = lib.mkForce false;
  };

  networking.hostName = "dns1";

  # The Pi uses its own Pi-hole. resolved would fight FTL for port 53.
  services.resolved.enable = false;
  networking.nameservers = lib.mkForce ["127.0.0.1"];

  # The Pi has no clock of its own, and Unbound can't check signatures while the time is wrong. So
  # these are addresses, Cloudflare's time servers, and don't need DNS.
  services.timesyncd.servers = ["162.159.200.1" "162.159.200.123"];

  # A bad deploy here cuts off the lab, and us from fixing it. `just deploy` does this login, which
  # needs no touch.
  services.deploy-guard = {
    enable = true;
    user = "observer";
  };

  # PAM already refuses passwords over SSH, so don't offer the prompt either.
  services.openssh.settings.KbdInteractiveAuthentication = false;

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
