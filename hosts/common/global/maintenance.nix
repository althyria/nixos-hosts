{
  lib,
  pkgs,
  lab,
  ...
}: let
  # Runs as root. Only takes a unit that already failed, so it can't interrupt what works.
  restart-failed = pkgs.writeShellApplication {
    name = "restart-failed";
    runtimeInputs = [pkgs.systemd];
    text = ''
      unit=''${1:-}
      if [[ $# -ne 1 || ! $unit =~ ^[A-Za-z0-9][A-Za-z0-9@._-]*$ ]]; then
        echo "needs a unit" >&2
        exit 2
      fi
      systemctl is-failed --quiet "$unit" || { echo "$unit hasn't failed" >&2; exit 1; }
      systemctl restart "$unit"
    '';
  };

  # Our newest commit, which has to be signed with a YubiKey and pass CI.
  deploy = "${pkgs.systemd}/bin/systemctl start --no-block pull-deploy.service";

  # Only dns1 has this. It writes its result to the log.
  profile = "${pkgs.systemd}/bin/systemctl start profile.service";

  # All the maintenance key can do. It never gets a shell.
  commands = pkgs.writeShellApplication {
    name = "maintenance";
    text = ''
      read -ra words <<< "''${SSH_ORIGINAL_COMMAND:-}" || true

      case "''${#words[@]} ''${words[0]:-}" in
        "2 restart") exec /run/wrappers/bin/sudo -n ${lib.getExe restart-failed} "''${words[1]}" ;;
        "1 deploy") exec /run/wrappers/bin/sudo -n ${deploy} ;;
        "1 profile") exec /run/wrappers/bin/sudo -n ${profile} ;;
        *) echo "use: restart <failed unit>, deploy or profile" >&2; exit 2 ;;
      esac
    '';
  };

  options = lib.concatStringsSep "," [
    "restrict"
    ''from="${lib.concatStringsSep "," (lib.attrValues lab.subnets)}"''
    ''command="${lib.getExe commands}"''
  ];
in {
  # Lets Claude restart what failed and start our own deploy, without a YubiKey touch. Everything
  # else still needs one.
  users = {
    users.maintenance = {
      isSystemUser = true;
      group = "maintenance";
      # sshd needs a shell to run the command above.
      useDefaultShell = true;
      openssh.authorizedKeys.keys = [
        "${options} ${lib.fileContents ../../../keys/maintenance.pub}"
      ];
    };
    groups.maintenance = {};
  };

  security.sudo.extraRules = [
    {
      users = ["maintenance"];
      commands =
        map (command: {
          inherit command;
          options = ["NOPASSWD"];
        }) [
          (lib.getExe restart-failed)
          deploy
          profile
        ];
    }
  ];
}
