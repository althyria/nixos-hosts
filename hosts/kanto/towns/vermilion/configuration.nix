{modulesPath, ...}: {
  imports = [
    # Global configuration.
    ../../../common/global/age.nix
    ../../../common/global/common.nix
    # Include services for this host.
    ../../../common/services/traefik
    ../../../common/services/crowdsec
    ../../../common/services/authelia
    # Include backups for this host.
    ./backups.nix
    # Include our secrets for this host.
    ./secrets
    # Proxmox LXC.
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
  ];

  # Configuration for Nix.
  nix.settings = {
    sandbox = false;
  };

  # Setup ProxmoxLXC.
  proxmoxLXC = {
    manageNetwork = false;
    privileged = false;
  };

  # Let Proxmox host handle fstrim
  services.fstrim.enable = false;

  # LXC networking needs the firewall opened for sshd explicitly.
  services.openssh.openFirewall = true;

  # Open HTTP/HTTPS for Traefik.
  networking.firewall.allowedTCPPorts = [80 443];

  # Cache DNS lookups to improve performance
  services.resolved.settings.Resolve = {
    Cache = "yes";
    CacheFromLocalhost = "yes";
  };

  # Don't change this ...
  system.stateVersion = "26.05";
}
