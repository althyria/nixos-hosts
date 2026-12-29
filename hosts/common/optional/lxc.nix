{modulesPath, ...}: {
  # Everything our unprivileged LXCs on Proxmox have in common.
  imports = [
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
  ];

  # Proxmox sets up the network and hostname.
  proxmoxLXC = {
    manageNetwork = false;
    privileged = false;
  };

  # An unprivileged container can't create the build sandbox.
  nix.settings.sandbox = false;

  # The Proxmox host trims the disks.
  services.fstrim.enable = false;

  # The LXC module doesn't open the firewall for sshd by itself.
  services.openssh.openFirewall = true;

  # Cache DNS lookups, also those answered by a local resolver.
  services.resolved.settings.Resolve = {
    Cache = "yes";
    CacheFromLocalhost = "yes";
  };
}
