{
  lib,
  lab,
  pkgs,
  ...
}: let
  # Our game servers. Every name of ours leads to Traefik, so it passes them on.
  games = {
    minecraft = {
      protocol = "tcp";
      port = 25565;
    };
    factorio = {
      protocol = "udp";
      port = 34197;
    };
    terraria = {
      protocol = "tcp";
      port = 7777;
    };
  };

  # Games don't tell which name they were given, so each has its port to itself.
  passOn = protocol: rule: let
    using = lib.filterAttrs (_: game: game.protocol == protocol) games;
  in {
    routers =
      lib.mapAttrs (name: _:
        {
          entryPoints = [name];
          service = name;
        }
        // rule)
      using;

    services =
      lib.mapAttrs (_: game: {
        loadBalancer.servers = [{address = "fuchsia.home.arpa:${toString game.port}";}];
      })
      using;
  };
in {
  services.traefik = {
    staticConfigOptions.entryPoints =
      lib.mapAttrs (_: game:
        {address = ":${toString game.port}/${game.protocol}";}
        // lib.optionalAttrs (game.protocol == "udp") {
          # The default of 3 seconds would drop players at the first hiccup.
          udp.timeout = "30s";
        })
      games;

    dynamicConfigOptions = {
      tcp = passOn "tcp" {rule = "HostSNI(`*`)";};
      udp = passOn "udp" {};
    };
  };

  # A deploy can restart Traefik, which disconnects everyone. We only talk to fuchsia for a player.
  services.pull-deploy.waitWhile = let
    connections = "${pkgs.iproute2}/bin/ss -H --tcp --udp --numeric state established";
  in "[[ -n $(${connections} dst ${lab.hosts.fuchsia}) ]]";

  # Only for us at home.
  networking.firewall.extraCommands = lib.concatMapStrings (game: ''
    iptables -A nixos-fw -p ${game.protocol} -s ${lab.subnets.house} \
      --dport ${toString game.port} -j nixos-fw-accept
  '') (lib.attrValues games);
}
