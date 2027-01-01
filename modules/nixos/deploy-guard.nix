{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf mkOption types;
  cfg = config.services.deploy-guard;

  # The system we go back to. It only exists while a deploy waits for its login.
  previous = "/var/lib/deploy-guard/previous";

  guard = pkgs.writeShellApplication {
    name = "deploy-guard";
    runtimeInputs = [config.nix.package config.systemd.package pkgs.coreutils];
    text = ''
      previous=${previous}

      # Whether our user logged in since this system became active.
      is_confirmed() {
        local since
        since=$(stat --format=%Y /run/current-system)
        journalctl --quiet --boot --since="@$since" --lines=1 _COMM=sshd-session _UID=0 \
          --grep=${lib.escapeShellArg "^Accepted publickey for ${cfg.user} "} >/dev/null
      }

      # Not one of our units, so a deploy can't stop it.
      start_timer() {
        systemctl stop deploy-guard.timer 2>/dev/null || true
        systemd-run --quiet --collect --unit=deploy-guard --on-active=${cfg.timeout} \
          --timer-property=AccuracySec=1s "$0" check
      }

      case "$1" in
        # Before a deploy. One that nobody confirmed yet isn't worth going back to.
        prepare)
          if [[ $(readlink -f /run/current-system) == $(readlink -f "$2") ]]; then exit; fi
          if [[ ! -L $previous ]] || is_confirmed; then
            mkdir -p "''${previous%/*}"
            ln -sfn "$(readlink -f /run/current-system)" "$previous"
          fi
          start_timer
          echo "going back in ${cfg.timeout}, unless ${cfg.user} logs in after the deploy"
          ;;

        # After a restart in the middle of it, such as when someone pulls the plug.
        resume) start_timer ;;

        check)
          system=$(readlink -f "$previous")
          if [[ $(readlink -f /run/current-system) == "$system" ]]; then
            echo "the deploy never became active"
          elif is_confirmed; then
            echo "${cfg.user} logged in, keeping this system"
          else
            echo "${cfg.user} didn't log in, going back to $system" >&2
            nix-env --profile /nix/var/nix/profiles/system --set "$system"
            NIXOS_NO_CHECK=1 "$system/bin/switch-to-configuration" boot
            # Only a restart also undoes what a switch leaves behind, such as network devices.
            systemctl reboot
          fi
          rm "$previous"
          ;;
      esac
    '';
  };
in {
  options.services.deploy-guard = {
    enable = mkEnableOption ''
      going back to the previous system after a deploy, unless someone can still log in over SSH
    '';

    user = mkOption {
      type = types.str;
      example = "observer";
      description = "Whose login, with a key, shows that the deploy didn't lock us out.";
    };

    timeout = mkOption {
      type = types.str;
      default = "5min";
      description = "How long to wait for that login, counted from the start of the deploy.";
    };
  };

  config = mkIf cfg.enable {
    # nixos-rebuild runs this without any tools, so those are all in our script.
    system.preSwitchChecks.deploy-guard = ''
      case "''${2:-}" in
        switch | test) ${lib.getExe guard} prepare "$1" ;;
      esac
    '';

    systemd.services.deploy-guard-resume = {
      description = "Keep waiting for a login after a deploy";
      wantedBy = ["multi-user.target"];
      unitConfig.ConditionPathIsSymbolicLink = previous;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe guard} resume";
      };
    };
  };
}
