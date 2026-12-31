{
  lib,
  config,
  lab,
  modulesPath,
  ...
}: let
  inherit (import ./vars.nix) house wifiSsids;
in {
  imports = [
    # Services
    ./services/wireguard.nix
    ./services/firewall.nix
    ./services/nftables.nix
    ./services/shaping.nix
    ./services/unbound.nix
    ./services/sinkhole.nix
    # Secrets
    ./secrets
    # Generic aarch64 image, boots the Pi 4 through U-Boot.
    # Built natively under qemu-user so we hit the binary cache.
    (modulesPath + "/installer/sd-card/sd-image-aarch64.nix")
    # No hardware scan, the image mounts by label.
  ];

  # Boot with extlinux, and route between the lab, house and VPN.
  boot = {
    loader = {
      grub.enable = false;
      generic-extlinux-compatible.enable = true;
    };
    kernel.sysctl."net.ipv4.ip_forward" = 1;
    # The image enables ZFS, but we only boot off ext4.
    supportedFilesystems.zfs = lib.mkForce false;
  };

  # Let networkd own all addressing, every interface is static.
  networking = {
    hostName = "dns1";
    useNetworkd = true;
    useDHCP = false;
    # The Pi 4 NIC would be named end0, keep eth0 and wlan0 as the firewall expects.
    usePredictableInterfaceNames = false;
  };

  # The Pi's WiFi chip needs non-free firmware.
  hardware.enableRedistributableFirmware = true;

  # Connect to the house WiFi with iwd.
  networking.wireless.iwd = {
    enable = true;
    settings = {
      General = {
        EnableNetworkConfiguration = false; # networkd owns addressing
        Country = "AU"; # Without it, the Pi may not use every 5 GHz channel
      };
      Settings.AutoConnect = true;
    };
  };

  # The Pi uses its own Pi-hole. resolved would fight FTL for port 53.
  services.resolved.enable = false;
  networking.nameservers = lib.mkForce ["127.0.0.1"];

  # The Pi has no clock of its own, and Unbound can't check signatures while the time is wrong. So
  # these are addresses, Cloudflare's time servers, and don't need DNS.
  services.timesyncd.servers = ["162.159.200.1" "162.159.200.123"];

  # PAM already refuses passwords over SSH, so don't offer the prompt either.
  services.openssh.settings.KbdInteractiveAuthentication = false;

  systemd = {
    network.enable = true;

    # iwd only reads credentials from its state dir, so copy the secret in on start.
    services.iwd.preStart =
      lib.concatMapStrings (ssid: ''
        install -Dm600 ${config.age.secrets.wifi-psk.path} /var/lib/iwd/${ssid}.psk
      '')
      wifiSsids;

    network.networks = {
      # Uplink to the house LAN, the only route out.
      "10-wlan0" = {
        matchConfig.Name = "wlan0";
        address = ["${house.address}/24"];
        gateway = [house.gateway];
        linkConfig.RequiredForOnline = "routable";
      };

      # The lab LAN. Keep the address up even when the switch is unplugged.
      "20-lan" = {
        matchConfig.Name = "eth0";
        address = ["${lab.gateway}/24"];
        networkConfig.ConfigureWithoutCarrier = true;
        linkConfig.RequiredForOnline = "no";
      };
    };
  };

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
