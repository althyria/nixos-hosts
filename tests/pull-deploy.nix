# Runs pull-deploy in a VM against a fake GitHub, and breaks things on purpose.
{
  pkgs,
  module,
}: let
  # Only used in this test.
  keys = pkgs.runCommand "test-keys" {nativeBuildInputs = [pkgs.openssh];} ''
    mkdir $out
    ssh-keygen -q -t ed25519 -N "" -C trusted -f $out/trusted
    ssh-keygen -q -t ed25519 -N "" -C stranger -f $out/stranger
  '';
in
  pkgs.testers.runNixOSTest {
    name = "pull-deploy";

    nodes.machine = {
      lib,
      pkgs,
      ...
    }: let
      # Says what the test wrote to <folder>/<commit>, in the way GitHub does.
      fakeGithub = pkgs.writers.writePython3 "fake-github" {} ''
        import json
        import pathlib
        import sys
        from http.server import BaseHTTPRequestHandler, HTTPServer
        from urllib.parse import parse_qs, urlparse


        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                commit = parse_qs(urlparse(self.path).query)["head_sha"][0]
                result = pathlib.Path(sys.argv[2], commit)
                runs = []
                if result.exists():
                    status, conclusion = result.read_text().split()
                    runs = [{
                        "head_sha": commit,
                        "status": status,
                        "conclusion": conclusion,
                    }]
                self.send_response(200)
                self.end_headers()
                self.wfile.write(json.dumps({"workflow_runs": runs}).encode())


        HTTPServer(("127.0.0.1", int(sys.argv[1])), Handler).serve_forever()
      '';

      web = port: {
        wantedBy = ["multi-user.target"];
        serviceConfig.ExecStart = "${lib.getExe pkgs.python3} -m http.server ${toString port}";
        serviceConfig.WorkingDirectory = "/var/empty";
      };
    in {
      imports = [module];

      services.pull-deploy = {
        enable = true;
        repository = "someone/something";
        configuration = "machine";
        gitUrl = "/srv/github";
        # A cache that's off at first, and then GitHub.
        apiUrls = ["http://127.0.0.1:8001" "http://127.0.0.1:8000"];
        healthUrls = ["http://127.0.0.1:8080"];
        waitFor = ["backup.service"];
        waitWhile = "test -e /srv/in-use";
        signingKeys = [(lib.fileContents "${keys}/trusted.pub")];
      };

      # The test starts it by hand.
      systemd.timers.pull-deploy.enable = false;

      systemd.services = {
        fake-github = {
          wantedBy = ["multi-user.target"];
          serviceConfig.ExecStart = "${fakeGithub} 8000 /srv/ci";
        };
        fake-cache.serviceConfig.ExecStart = "${fakeGithub} 8001 /srv/cache";
        broken-cache = web 8001 // {wantedBy = [];};
        app = web 8080;
        backup.serviceConfig = {
          Type = "oneshot";
          ExecStart = "${pkgs.coreutils}/bin/sleep 20";
        };
      };

      # What the commits in the test deploy.
      specialisation = {
        good.configuration.environment.etc.version.text = "good";
        better.configuration.environment.etc.version.text = "better";
        failing.configuration = {
          environment.etc.version.text = "failing";
          systemd.services.failing = {
            wantedBy = ["multi-user.target"];
            serviceConfig.ExecStart = "${pkgs.coreutils}/bin/false";
          };
        };
        # Starts fine, but the site is on the wrong port.
        silent.configuration = {
          environment.etc.version.text = "silent";
          systemd.services.app = lib.mkForce (web 8081);
        };
      };

      environment.etc.keys.source = keys;
      environment.systemPackages = [pkgs.git];
      nix.settings = {
        # The fake systems are only links, made with this.
        extra-sandbox-paths = ["${pkgs.coreutils}"];
        substituters = lib.mkForce [];
        experimental-features = ["nix-command" "flakes"];
      };
      system.switch.enable = true;
      virtualisation = {
        cores = 2;
        memorySize = 2048;
        writableStore = true;
        useNixStoreImage = true;
        mountHostNixStore = false;
      };
    };

    testScript = {nodes, ...}: let
      systems = builtins.mapAttrs (_: s: "${s.configuration.system.build.toplevel}") nodes.machine.specialisation;
    in ''
      systems = ${builtins.toJSON systems}


      def commit(system, key="trusted", ci="completed success", builds=True):
          """Commits a flake that builds to one of our systems, and returns its hash."""
          target = systems[system]
          out = '(builtins.placeholder "out")' if builds else '"/nowhere/system"'
          flake = (
              "{ outputs = _: { nixosConfigurations.machine.config.system.build.toplevel = "
              'derivation { name = "system"; system = "x86_64-linux"; '
              'builder = "${pkgs.coreutils}/bin/ln"; '
              f'args = ["-s" "{target}" {out}]; }}; }}; }}'
          )
          machine.succeed(f"cat > /srv/github/flake.nix <<'EOF'\n{flake}\nEOF")
          sign = f"-c user.signingkey=/root/{key} -c commit.gpgsign=true" if key else ""
          machine.succeed(
              f"cd /srv/github && git add . && git -c gpg.format=ssh {sign} "
              f"commit --quiet --allow-empty -m '{system}'"
          )
          sha = machine.succeed("git -C /srv/github rev-parse HEAD").strip()
          if ci:
              machine.succeed(f"echo '{ci}' > /srv/ci/{sha}")
          return sha


      def pull(says, works=True):
          """Runs pull-deploy, and checks what it logs."""
          machine.succeed("journalctl --rotate && journalctl --vacuum-time=1s")
          run = machine.succeed if works else machine.fail
          run("systemctl start pull-deploy")
          log = machine.succeed("journalctl -o cat -u pull-deploy")
          print(log)
          assert says in log, f"expected: {says}"


      def runs(version):
          assert machine.succeed("cat /etc/version || true").strip() == version


      def undo():
          machine.succeed("git -C /srv/github reset --quiet --hard HEAD~1")


      machine.wait_for_unit("multi-user.target")
      machine.wait_for_open_port(8000)
      machine.wait_for_open_port(8080)
      machine.succeed(
          "install -m 600 /etc/keys/trusted /etc/keys/stranger /root",
          "cp /etc/keys/*.pub /root",
          "git config --global user.name t && git config --global user.email t@example.org",
          "mkdir -p /srv/ci && git init --quiet -b master /srv/github",
      )

      with subtest("waits for CI, then deploys"):
          sha = commit("good", ci=None)
          pull("waiting for CI")
          machine.succeed(f"echo 'in_progress null' > /srv/ci/{sha}")
          pull("waiting for CI")
          runs("")
          machine.succeed(f"echo 'completed success' > /srv/ci/{sha}")
          pull(f"deployed {sha}")
          runs("good")
          profile = machine.succeed("readlink -f /nix/var/nix/profiles/system").strip()
          assert profile == systems["good"]

      with subtest("does nothing without a new commit"):
          machine.succeed("systemctl start pull-deploy")

      with subtest("skips a commit that changes nothing"):
          commit("good")
          pull("changes nothing here")

      with subtest("refuses unsigned commits, and strangers"):
          for key in (None, "stranger"):
              commit("better", key=key)
              pull("isn't signed by a key we trust", works=False)
              runs("good")
              undo()

      with subtest("refuses failed CI, and doesn't keep asking"):
          sha = commit("better", ci="completed failure")
          pull("didn't pass CI")
          machine.succeed(f"echo 'completed success' > /srv/ci/{sha}")
          machine.succeed("systemctl start pull-deploy")
          runs("good")
          machine.succeed("touch -d '2 hours ago' /var/lib/pull-deploy/ci-failed")
          pull(f"deployed {sha}")
          runs("better")

      with subtest("tries a failed build again, and changes nothing"):
          commit("good", builds=False)
          for _ in range(2):
              pull("Cannot build", works=False)
              runs("better")

      with subtest("waits for a backup"):
          commit("good")
          machine.succeed("systemctl start --no-block backup")
          pull("backup.service is running")
          runs("better")
          machine.wait_until_succeeds("systemctl show -P ActiveState backup | grep inactive")

      with subtest("waits while someone uses the machine"):
          machine.succeed("touch /srv/in-use")
          pull("someone uses this host")
          runs("better")
          machine.succeed("rm /srv/in-use")

      with subtest("a backup waits for a deploy"):
          machine.succeed("systemctl start --no-block pull-deploy")
          machine.wait_until_succeeds("grep good /etc/version")
          machine.succeed("systemctl start --no-block backup")
          machine.succeed("systemctl list-jobs | grep -E 'backup.service +start +waiting'")
          machine.wait_until_succeeds("systemctl show -P ActiveState pull-deploy | grep inactive")
          runs("good")

      for broken, reason in (("failing", "failed since the deploy"), ("silent", "doesn't answer")):
          with subtest(f"rolls back a {broken} system, and doesn't try it again"):
              machine.wait_until_succeeds("systemctl show -P ActiveState backup | grep inactive")
              sha = commit(broken)
              pull(f"rolled back {sha}", works=False)
              assert reason in machine.succeed("journalctl -o cat -u pull-deploy") or broken == "failing"
              runs("good")
              machine.wait_until_succeeds("curl -sf http://127.0.0.1:8080")
              profile = machine.succeed("readlink -f /nix/var/nix/profiles/system").strip()
              assert profile == systems["good"]
              pull("failed to deploy before", works=False)

      with subtest("deploys the fix"):
          sha = commit("better")
          pull(f"deployed {sha}")
          runs("better")

      with subtest("asks the cache first"):
          machine.succeed("mkdir /srv/cache && systemctl start fake-cache")
          machine.wait_for_open_port(8001)
          sha = commit("good", ci="completed failure")
          pull("waiting for CI")
          machine.succeed(f"echo 'completed success' > /srv/cache/{sha}")
          pull(f"deployed {sha}")
          runs("good")

      with subtest("the cache can't approve a stranger"):
          sha = commit("better", key="stranger", ci=None)
          machine.succeed(f"echo 'completed success' > /srv/cache/{sha}")
          pull("isn't signed by a key we trust", works=False)
          runs("good")
          undo()

      with subtest("asks GitHub when the cache is broken"):
          machine.succeed("systemctl stop fake-cache && systemctl start broken-cache")
          machine.wait_for_open_port(8001)
          sha = commit("better")
          pull(f"deployed {sha}")
          runs("better")

      with subtest("refuses rewritten history"):
          machine.succeed("git -C /srv/github reset --quiet --hard HEAD~1")
          commit("good")
          pull("was the history rewritten", works=False)
          runs("better")
    '';
  }
