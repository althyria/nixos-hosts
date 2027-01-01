{
  config,
  lab,
  ...
}: let
  cfg = config.services.terraria;
in {
  services.terraria = {
    enable = true;
    maxPlayers = 8;
    noUPnP = true;
    # Makes a new world if there's none yet. An old one can go in its place.
    worldPath = "${cfg.dataDir}/worlds/kanto.wld";
    autoCreatedWorldSize = "large";
  };

  systemd.tmpfiles.rules = ["d ${cfg.dataDir}/worlds 0750 terraria terraria -"];

  # It has no password, so only for us at home, also through Traefik.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${lab.subnets.house},${lab.hosts.vermilion} \
      --dport ${toString cfg.port} -j nixos-fw-accept
  '';
}
