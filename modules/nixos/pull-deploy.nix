{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkOption types;
  cfg = config.services.pull-deploy;

  allowedSigners = pkgs.writeText "pull-deploy-allowed-signers" (
    lib.concatMapStrings (key: ''* namespaces="git" ${key}'' + "\n") cfg.signingKeys
  );

  runsUrls = map (url: "${url}/actions/workflows/${cfg.workflow}/runs") cfg.apiUrls;

  deploy = pkgs.writeShellApplication {
    name = "pull-deploy";
    runtimeInputs = [
      config.nix.package
      config.systemd.package
      pkgs.coreutils
      pkgs.curl
      pkgs.findutils
      pkgs.gawk
      pkgs.git
      pkgs.jq
      pkgs.openssh
    ];
    text = ''
      git_url=${lib.escapeShellArg cfg.gitUrl}
      runs_urls=(${lib.escapeShellArgs runsUrls})
      branch=${lib.escapeShellArg cfg.branch}
      configuration=${lib.escapeShellArg cfg.configuration}
      busy_units=(${lib.escapeShellArgs cfg.waitFor})
      allowed_signers=${allowedSigners}
      health_urls=(${lib.escapeShellArgs cfg.healthUrls})
      in_use() { ${cfg.waitWhile}; }

      ${builtins.readFile ./pull-deploy.sh}
    '';
  };
in {
  options.services.pull-deploy = {
    enable = mkEnableOption "deploying this host from GitHub, once a commit is signed and passed CI";

    repository = mkOption {
      type = types.str;
      example = "owner/nixos-hosts";
      description = "The public GitHub repository with our flake.";
    };

    branch = mkOption {
      type = types.str;
      default = "master";
      description = "Branch to deploy.";
    };

    configuration = mkOption {
      type = types.str;
      default = config.networking.hostName;
      defaultText = lib.literalExpression "config.networking.hostName";
      description = "Name of this host in the flake's `nixosConfigurations`.";
    };

    signingKeys = mkOption {
      type = types.nonEmptyListOf types.singleLineStr;
      example = ["ssh-ed25519 AAAA... me@example.org"];
      description = "SSH public keys we trust. The newest commit must be signed by one of them.";
    };

    workflow = mkOption {
      type = types.str;
      default = "ci.yml";
      description = "GitHub Actions workflow that must succeed for a commit.";
    };

    interval = mkOption {
      type = types.str;
      default = "5min";
      description = "How long to wait between two checks.";
    };

    waitFor = mkOption {
      type = types.listOf types.str;
      default = [];
      example = ["borgmatic.service"];
      description = "Units that must not run during a deploy, such as backups.";
    };

    waitWhile = mkOption {
      type = types.singleLineStr;
      default = "false";
      example = "systemctl is-active --quiet game.service";
      description = "Command that succeeds while someone uses this host, so a deploy waits.";
    };

    healthUrls = mkOption {
      type = types.listOf types.str;
      default = [];
      example = ["http://localhost:8080"];
      description = "Addresses that must answer after a deploy, or we roll back.";
    };

    gitUrl = mkOption {
      type = types.str;
      default = "https://github.com/${cfg.repository}.git";
      defaultText = lib.literalExpression ''"https://github.com/''${repository}.git"'';
      description = "Where to fetch commits.";
    };

    apiUrls = mkOption {
      type = types.nonEmptyListOf types.str;
      default = ["https://api.github.com/repos/${cfg.repository}"];
      defaultText = lib.literalExpression ''["https://api.github.com/repos/''${repository}"]'';
      description = ''
        Where to ask if a commit passed CI. The first one that answers counts, so a cache can go in
        front of GitHub.
      '';
    };
  };

  config = mkIf cfg.enable {
    systemd.services =
      {
        pull-deploy = {
          description = "Deploy the newest commit that is signed and passed CI";
          wants = ["network-online.target"];
          after = ["network-online.target"];

          # It switches the system it runs on, so a switch must leave it alone.
          restartIfChanged = false;
          unitConfig.X-StopOnRemoval = false;

          environment.HOME = "/root";
          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.getExe deploy;
            StateDirectory = "pull-deploy";
            StateDirectoryMode = "0700";
          };
        };
      }
      # A backup that wants to start during a deploy waits until it's done.
      // lib.genAttrs (map (lib.removeSuffix ".service") cfg.waitFor) (_: {
        after = ["pull-deploy.service"];
      });

    systemd.timers.pull-deploy = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = cfg.interval;
        OnUnitInactiveSec = cfg.interval;
        # Spread our hosts out a little.
        RandomizedDelaySec = "30s";
      };
    };
  };
}
