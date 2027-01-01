# Deploys systems that lock us out, and checks that the machine goes back by itself.
{
  pkgs,
  module,
}: let
  # Only used in this test.
  keys = pkgs.runCommand "test-keys" {nativeBuildInputs = [pkgs.openssh];} ''
    mkdir $out
    ssh-keygen -q -t ed25519 -N "" -f $out/key
  '';
in
  pkgs.testers.runNixOSTest {
    name = "deploy-guard";

    nodes = {
      machine = {lib, ...}: {
        imports = [module];

        services.deploy-guard = {
          enable = true;
          user = "observer";
          timeout = "40s";
        };

        services.openssh = {
          enable = true;
          openFirewall = false;
        };
        networking.firewall.allowedTCPPorts = [22];

        users.users = lib.genAttrs ["observer" "someone"] (_: {
          isNormalUser = true;
          openssh.authorizedKeys.keys = [(lib.fileContents "${keys}/key.pub")];
        });

        # What the test deploys.
        specialisation = {
          good.configuration.environment.etc.version.text = "good";
          locked.configuration = {
            environment.etc.version.text = "locked";
            networking.firewall.allowedTCPPorts = lib.mkForce [];
          };
        };

        # It has to start the system we go back to, like a real one.
        boot.loader.systemd-boot.enable = true;
        boot.loader.timeout = 0;
        virtualisation = {
          useBootLoader = true;
          useEFIBoot = true;
        };
        system.switch.enable = true;
      };

      client = {};
    };

    testScript = {nodes, ...}: let
      inherit (nodes.machine) specialisation system;
      toplevel = name: specialisation.${name}.configuration.system.build.toplevel;
    in ''
      BASE = "${system.build.toplevel}"
      GOOD = "${toplevel "good"}"
      LOCKED = "${toplevel "locked"}"


      def login(user):
          return (
              "ssh -n -i /root/key -o BatchMode=yes -o ConnectTimeout=3 "
              f"-o StrictHostKeyChecking=no {user}@machine true"
          )


      def deploy(system):
          machine.succeed(
              f"nix-env --profile /nix/var/nix/profiles/system --set {system}",
              # As nixos-rebuild does it, which leaves out our PATH.
              "systemd-run --collect --no-ask-password --pipe --quiet --service-type=exec --wait "
              f"{system}/bin/switch-to-configuration switch >&2",
          )
          assert running() == system


      def running():
          return machine.succeed("readlink -f /run/current-system").strip()


      def went_back(system):
          """Waits for the restart, and checks that everything is as before."""
          machine.wait_for_shutdown()
          machine.start()
          machine.wait_for_unit("multi-user.target")
          assert running() == system, running()
          profile = machine.succeed("readlink -f /nix/var/nix/profiles/system").strip()
          assert profile == system, profile
          machine.fail("test -L /var/lib/deploy-guard/previous")
          client.wait_until_succeeds(login("observer"), timeout=30)


      start_all()
      client.wait_for_unit("multi-user.target")
      client.succeed("install -m 600 ${keys}/key /root/key")
      client.wait_until_succeeds(login("observer"), timeout=60)

      with subtest("keeps a system that lets us in"):
          deploy(GOOD)
          client.succeed(login("observer"))
          machine.wait_until_fails("test -L /var/lib/deploy-guard/previous", timeout=60)
          assert running() == GOOD

      with subtest("another user's login isn't enough, and neither is one from before"):
          deploy(BASE)
          client.succeed(login("someone"))
          went_back(GOOD)

      with subtest("goes back when we're locked out"):
          deploy(LOCKED)
          client.fail(login("observer"))
          went_back(GOOD)

      with subtest("goes back when someone pulls the plug meanwhile"):
          deploy(LOCKED)
          machine.succeed("sync")
          machine.crash()
          machine.start()
          machine.wait_for_unit("multi-user.target")
          assert running() == LOCKED, running()
          went_back(GOOD)

      with subtest("deploying the same system again changes nothing"):
          deploy(GOOD)
          machine.fail("test -L /var/lib/deploy-guard/previous")
    '';
  }
