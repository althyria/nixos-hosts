{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkOption mkPackageOption optional optionals types;
  cfg = config.services.opengist;

  # systemd can manage the folder for us, but only below /var/lib.
  inVarLib = lib.hasPrefix "/var/lib/" cfg.stateDir;
in {
  options.services.opengist = {
    enable = mkEnableOption "Opengist, a self-hosted pastebin powered by Git";

    package = mkPackageOption pkgs "opengist" {};

    stateDir = mkOption {
      type = types.path;
      default = "/var/lib/opengist";
      description = ''
        Where Opengist keeps its database and gists. Below `/var/lib`, existing files are
        handed to the `opengist` user. Anywhere else, change their owner yourself.
        Home directories don't work, because the service can't see them.
      '';
    };

    address = mkOption {
      type = types.str;
      default = "127.0.0.1";
      example = "0.0.0.0";
      description = "Address to listen on.";
    };

    port = mkOption {
      type = types.port;
      default = 6157;
      description = "Port to listen on.";
    };

    openFirewall = mkOption {
      type = types.bool;
      default = false;
      description = "Whether to open the port in the firewall.";
    };

    customDir = mkOption {
      type = types.nullOr types.path;
      default = null;
      example = lib.literalExpression "./assets";
      description = "Directory with custom assets and pages, such as a logo.";
    };

    environment = mkOption {
      type = types.attrsOf types.str;
      default = {};
      example = {OG_CUSTOM_NAME = "My gists";};
      description = ''
        Settings, as environment variables. See
        <https://opengist.io/docs> for the full list.
        These end up in the Nix store, so put secrets in `environmentFile`.
      '';
    };

    environmentFile = mkOption {
      # Not a path, so the secret can't be copied to the Nix store by accident.
      type = types.nullOr types.str;
      default = null;
      example = "/run/secrets/opengist.env";
      description = "File with secret settings, such as `OG_OIDC_SECRET`.";
    };
  };

  config = mkIf cfg.enable {
    users = {
      users.opengist = {
        isSystemUser = true;
        group = "opengist";
        home = cfg.stateDir;
      };
      groups.opengist = {};
    };

    systemd.services.opengist = {
      description = "Opengist";
      wants = ["network-online.target"];
      after = ["network-online.target"];
      wantedBy = ["multi-user.target"];

      unitConfig.RequiresMountsFor = [cfg.stateDir];

      path = [pkgs.git];

      environment =
        {
          OG_OPENGIST_HOME = cfg.stateDir;
          OG_HTTP_HOST = cfg.address;
          OG_HTTP_PORT = toString cfg.port;
        }
        // cfg.environment;

      serviceConfig = {
        ExecStart = lib.getExe cfg.package;
        EnvironmentFile = optional (cfg.environmentFile != null) cfg.environmentFile;
        User = "opengist";
        Group = "opengist";
        Restart = "on-failure";

        # Also hands existing files to our user, if the folder belongs to someone else.
        StateDirectory = mkIf inVarLib (lib.removePrefix "/var/lib/" cfg.stateDir);
        StateDirectoryMode = "0750";
        ReadWritePaths = mkIf (!inVarLib) [cfg.stateDir];
        WorkingDirectory = cfg.stateDir;
        BindReadOnlyPaths =
          optional (cfg.customDir != null) "${cfg.customDir}:${cfg.stateDir}/custom";

        # Sandbox
        CapabilityBoundingSet = "";
        LockPersonality = true;
        MemoryDenyWriteExecute = true;
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateTmp = true;
        ProtectControlGroups = true;
        ProtectHome = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectSystem = "strict";
        RestrictAddressFamilies = ["AF_UNIX" "AF_INET" "AF_INET6"];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
      };
    };

    systemd.tmpfiles.settings = mkIf (!inVarLib) {
      "10-opengist".${cfg.stateDir}.d = {
        user = "opengist";
        group = "opengist";
        mode = "0750";
      };
    };

    networking.firewall.allowedTCPPorts = optionals cfg.openFirewall [cfg.port];
  };
}
