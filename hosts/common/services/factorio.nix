{
  config,
  lab,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.factorio;

  # The server comes with the Space Age expansion switched on, and then nobody can join without it.
  mods = pkgs.writeText "mod-list.json" (builtins.toJSON {
    mods =
      [
        {
          name = "base";
          enabled = true;
        }
      ]
      ++ map (name: {
        inherit name;
        enabled = false;
      }) ["elevated-rails" "quality" "recycler" "space-age"];
  });

  # For relaxed building: the natives only fight back. This only counts for a new world.
  mapSettings = pkgs.writeText "map-gen-settings.json" (builtins.toJSON {peaceful_mode = true;});

  stateDir = "/var/lib/${cfg.stateDirName}";
in {
  # Players need exactly this version. The world pauses while nobody is on.
  services.factorio = {
    enable = true;
    game-name = "Kanto";
    # Continue from the newest save, also after a crash.
    loadLatestSave = true;
    autosave-interval = 10;
  };

  systemd.services.factorio.preStart = lib.mkBefore ''
    install -D --mode=600 ${mods} ${stateDir}/mods/mod-list.json

    # Before NixOS makes one with the default settings.
    save=${stateDir}/saves/${cfg.saveName}.zip
    if [[ ! -e $save ]]; then
      ${lib.getExe' cfg.package "factorio"} --config=${cfg.configFile} --create="$save" \
        --map-gen-settings=${mapSettings}
    fi
  '';

  # Only for us at home, also through Traefik.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p udp -s ${lab.subnets.house},${lab.hosts.vermilion} \
      --dport ${toString cfg.port} -j nixos-fw-accept
  '';
}
