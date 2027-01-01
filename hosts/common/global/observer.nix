{
  config,
  lib,
  pkgs,
  lab,
  ...
}: let
  # All the observer's key can do. It never gets a shell, as some service data is readable by
  # every user.
  observe = pkgs.writeShellApplication {
    name = "observe";
    runtimeInputs = [pkgs.coreutils pkgs.curl pkgs.iproute2 pkgs.systemd];
    text = ''
      read -r action unit _ <<< "''${SSH_ORIGINAL_COMMAND:-}" || true

      # Only plain unit names, so nothing can pass as an option or a pattern.
      need_unit() {
        [[ $unit =~ ^[A-Za-z0-9][A-Za-z0-9@._-]*$ ]] || { echo "$action needs a unit" >&2; exit 2; }
      }

      case "$action" in
        version) readlink -f /run/current-system /nix/var/nix/profiles/system ;;
        # Failed units, then jobs still waiting to finish, such as a backup that hangs.
        problems)
          systemctl list-units --failed --plain --no-legend --no-pager
          systemctl list-jobs --no-legend --no-pager
          ;;
        status) need_unit; systemctl status --no-pager --lines=0 "$unit" ;;
        logs) need_unit; journalctl --no-pager --lines=200 --unit="$unit" ;;
        # Addresses, which devices are around, and how full our queues are.
        network) ip -brief address; ip neighbour; tc -statistics qdisc ;;
        ${lib.optionalString config.services.prometheus.enable ''
        # Asks Prometheus, which can't be changed this way.
        metrics)
          curl --silent --get --data-urlencode "query=''${SSH_ORIGINAL_COMMAND#metrics }" \
            http://localhost:${toString config.services.prometheus.port}/api/v1/query
          ;;
      ''}
        *) echo "use: version, problems, network, status <unit> or logs <unit>" >&2; exit 2 ;;
      esac
    '';
  };

  options = lib.concatStringsSep "," [
    "restrict"
    ''from="${lib.concatStringsSep "," (lib.attrValues lab.subnets)}"''
    ''command="${lib.getExe observe}"''
  ];
in {
  # Lets `just status` and Claude look at a host without a YubiKey touch, but change nothing.
  users = {
    users.observer = {
      isSystemUser = true;
      group = "observer";
      extraGroups = ["systemd-journal"];
      # sshd needs a shell to run the command above.
      useDefaultShell = true;
      openssh.authorizedKeys.keys = [
        "${options} ${lib.fileContents ../../../keys/observer.pub}"
      ];
    };
    groups.observer = {};
  };
}
