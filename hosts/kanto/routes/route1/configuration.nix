{modulesPath, ...}: {
  imports = [
    # Global configuration.
    ../../../common/global/age.nix
    ../../../common/global/common.nix
    # Include services for this host.
    ../../../common/services/opencloud.nix
    # Include backups for this host.
    ./backups.nix
    # Include secrets for this host.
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

  # Open ports for our services.
  networking.firewall.allowedTCPPorts = [9200];

  # LXC networking needs the firewall opened for sshd explicitly.
  services.openssh.openFirewall = true;

  # Cache DNS lookups to improve performance
  services.resolved.settings.Resolve = {
    Cache = "yes";
    CacheFromLocalhost = "yes";
  };

  # Don't change this ...
  system.stateVersion = "26.05";
}
