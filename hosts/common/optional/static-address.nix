{
  config,
  lab,
  ...
}: {
  # For our VMs, as nobody hands out lab addresses. Proxmox sets those of our LXCs.
  networking = {
    useDHCP = false;
    interfaces.ens18.ipv4.addresses = [
      {
        address = lab.hosts.${config.networking.hostName};
        prefixLength = 24;
      }
    ];
    defaultGateway = lab.gateway;
    nameservers = [lab.gateway];
    search = ["home.arpa"];
  };
}
