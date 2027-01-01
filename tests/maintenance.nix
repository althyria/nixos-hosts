# Checks in a VM that the maintenance key, which needs no touch, can't do more than we meant.
{
  pkgs,
  lab,
}: let
  inherit (pkgs) lib;
  inherit
    (import (pkgs.path + "/nixos/tests/ssh-keys.nix") pkgs)
    snakeOilEd25519PrivateKey
    snakeOilEd25519PublicKey
    ;
  module = ../hosts/common/global/maintenance.nix;
  inherit (import module {inherit lib pkgs lab;}) users;

  address = ip: {
    networking.interfaces.eth1.ipv4.addresses = lib.mkForce [
      {
        address = ip;
        prefixLength = 24;
      }
    ];
  };

  # Writes down that it ran, and fails until it's allowed to work.
  service = {
    serviceConfig.Type = "oneshot";
    script = "echo ran >> /tmp/$1; test -e /tmp/fixed";
  };
in
  pkgs.testers.runNixOSTest {
    name = "maintenance";

    nodes = {
      host = lib.mkMerge [
        (address "10.42.0.21")
        {
          _module.args.lab = lab;
          imports = [module ../hosts/dns1/services/profile.nix];

          # The same limits, for a key the test has.
          users.users.maintenance.openssh.authorizedKeys.keys = lib.mkForce (
            map (lib.replaceStrings
              [(lib.fileContents ../keys/maintenance.pub)]
              [(lib.trim snakeOilEd25519PublicKey)])
            users.users.maintenance.openssh.authorizedKeys.keys
          );

          services.openssh.enable = true;
          systemd.services = {
            broken = service // {scriptArgs = "broken";};
            pull-deploy = service // {scriptArgs = "pull-deploy";};
            working = {
              wantedBy = ["multi-user.target"];
              serviceConfig.ExecStart = "${pkgs.coreutils}/bin/sleep infinity";
            };
          };
        }
      ];

      pc = address "10.42.0.54";
      stranger = address "10.42.1.54";
    };

    testScript = ''
      start_all()
      host.wait_for_unit("sshd.service")
      host.wait_for_unit("working.service")
      for machine in [pc, stranger]:
          machine.wait_for_unit("multi-user.target")
          machine.succeed("install -m600 ${snakeOilEd25519PrivateKey} /root/key")


      def operate(command, options=""):
          """Runs it the way we do, and returns whether it worked and what it said."""
          ssh = "ssh -i /root/key -o BatchMode=yes -o StrictHostKeyChecking=no"
          return pc.execute(f"{ssh} {options} maintenance@10.42.0.21 {command} 2>&1 </dev/null")


      def pid():
          return host.succeed("systemctl show -P MainPID working").strip()


      with subtest("restarts what failed"):
          host.fail("systemctl start broken")
          host.succeed("touch /tmp/fixed")
          status, output = operate("restart broken.service")
          assert status == 0, output
          host.fail("systemctl is-failed broken")

      with subtest("leaves what works alone"):
          before = pid()
          for unit in ["working.service", "working", "sshd.service", "nonexistent.service"]:
              status, output = operate(f"restart {unit}")
              assert status != 0 and "hasn't failed" in output, output
          assert pid() == before

      with subtest("starts our own deploy"):
          status, output = operate("deploy")
          assert status == 0, output
          host.wait_until_succeeds("grep ran /tmp/pull-deploy", timeout=20)

      with subtest("shows what the processor is busy with"):
          status, output = operate("profile")
          assert status == 0, output
          result = host.succeed("journalctl --no-pager -o cat -u profile")
          assert "Time in each function itself:" in result and "%" in result, result

      with subtest("nothing else gets through"):
          for command in [
              "",
              "id",
              "stop working",
              "restart",
              "restart --now",
              "'restart *'",
              "'restart broken;id'",
              "'restart $(id)'",
              "'restart broken working'",
              "'deploy now'",
              "'deploy;id'",
              "'profile id'",
              "'sudo -n id'",
          ]:
              status, output = operate(command)
              assert status != 0 and "uid=" not in output, f"{command}: {output}"
          assert operate("id", "-tt")[0] != 0
          pc.fail(
              "echo 'get /etc/passwd' | sftp -b - -i /root/key -o StrictHostKeyChecking=no "
              "maintenance@10.42.0.21"
          )
          pc.fail(
              "timeout 10 ssh -i /root/key -o BatchMode=yes -o StrictHostKeyChecking=no "
              "-o ExitOnForwardFailure=yes -W 127.0.0.1:22 maintenance@10.42.0.21 </dev/null"
          )
          assert pid() == before

      with subtest("the account itself has no other rights"):
          as_joy = "runuser -u maintenance -- /run/wrappers/bin/sudo -n"
          systemctl = "${pkgs.systemd}/bin/systemctl"
          for command in [
              "id",
              f"{systemctl} stop working",
              f"{systemctl} start working.service",
              f"{systemctl} start --no-block pull-deploy.service working.service",
          ]:
              host.fail(f"{as_joy} {command}")
          assert pid() == before

      with subtest("only from our own networks"):
          host.succeed("ip addr add 10.42.1.1/24 dev eth1")
          stranger.fail(
              "ssh -i /root/key -o BatchMode=yes -o StrictHostKeyChecking=no "
              "maintenance@10.42.1.1 deploy </dev/null"
          )
    '';
  }
