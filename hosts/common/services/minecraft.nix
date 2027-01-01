{
  config,
  inputs,
  lab,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.minecraft-servers;

  # Our mods and their settings. Change them there, then update the input and this hash together.
  modpack = pkgs.fetchPackwizModpack {
    src = inputs.minecraft-modpack;
    packHash = "sha256-X+mdQu1HBWz/SsFqq9/2uEOhB37u/q/IWNmlXwuM27o=";
  };
  inherit ((lib.importTOML "${inputs.minecraft-modpack}/pack.toml").versions) forge minecraft;

  port = 25565;
  unit = "minecraft-server-kanto.service";
  console = cfg.managementSystem.systemd-socket.stdinSocket.path "kanto";

  # The world changes all the time, so it has to hold still while we back it up.
  holdWorld = pkgs.writeShellScript "minecraft-hold-world" ''
    systemctl is-active --quiet ${unit} || exit 0
    since=$(date "+%F %T")
    printf 'save-off\nsave-all flush\n' > ${console}

    for _ in {1..60}; do
      journalctl --unit=${unit} --since="$since" --output=cat | grep -q "Saved the game" && exit 0
      sleep 1
    done
    echo "minecraft didn't save its world in time" >&2
    exit 1
  '';
  releaseWorld = pkgs.writeShellScript "minecraft-release-world" ''
    systemctl is-active --quiet ${unit} || exit 0
    echo save-on > ${console}
  '';
in {
  imports = [inputs.nix-minecraft.nixosModules.minecraft-servers];

  nixpkgs.overlays = [inputs.nix-minecraft.overlay];

  assertions = [
    {
      assertion = pkgs.forge-server.version == "${minecraft}-${forge}";
      message = "Our modpack needs Forge ${minecraft}-${forge}, change it in pkgs/forge-server.";
    }
  ];

  services.minecraft-servers = {
    enable = true;
    eula = true;
    dataDir = "/var/lib/minecraft";

    # Its log goes to the journal, and commands go in through a socket.
    managementSystem = {
      tmux.enable = false;
      systemd-socket.enable = true;
    };

    servers.kanto = {
      enable = true;
      package = pkgs.forge-server;
      # Packs this size want 8 GB. Keep fuchsia's memory in tofu/containers.tf well above that, as
      # Java needs some more and the other games run there too.
      jvmOpts = ["-Xms4G" "-Xmx8G"];

      serverProperties = {
        server-port = port;
        motd = "Kanto";
        difficulty = "normal";
        spawn-protection = 0;
        # Create's contraptions can look like flying, and that would kick us.
        allow-flight = true;
      };

      symlinks.mods = "${modpack}/mods";
      files.config = "${modpack}/config"; # Copied, as the mods write to it
    };
  };

  services.borgmatic.settings.commands = [
    {
      before = "action";
      when = ["create"];
      run = ["${holdWorld}"];
    }
    {
      after = "action";
      when = ["create"];
      run = ["${releaseWorld}"];
    }
  ];

  # Borgmatic gives up root's right to write everywhere, so let it write to the console.
  systemd.services.borgmatic.serviceConfig.SupplementaryGroups = ["minecraft"];

  # Only for us at home, also through Traefik.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${lab.subnets.house},${lab.hosts.vermilion} \
      --dport ${toString port} -j nixos-fw-accept
  '';
}
