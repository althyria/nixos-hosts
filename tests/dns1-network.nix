# Runs dns1's network in a VM, with the house, the lab and the Asus all on the same switch.
{
  pkgs,
  lab,
}: let
  inherit (pkgs) lib;
  inherit (import ../hosts/dns1/vars.nix) house;
  internet = "203.0.113";

  # Answers on a port with who it is, and which address asked.
  answer = pkgs.writers.writePython3 "answer" {} ''
    import socket
    import sys
    import threading

    name, ports = sys.argv[1], sys.argv[2:]


    def reply(peer):
        return f"{name} {peer[0]}\n".encode()


    def tcp(port):
        server = socket.create_server(("", port), backlog=50)
        while True:
            client, peer = server.accept()
            client.sendall(reply(peer))
            client.close()


    def udp(port):
        server = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        server.bind(("", port))
        while True:
            server.sendto(reply(peer := server.recvfrom(64)[1]), peer)


    threads = [
        threading.Thread(target=serve, args=(int(port),))
        for port in ports
        for serve in (tcp, udp)
    ]
    for thread in threads:
        thread.start()
  '';

  # A machine on our switch, or on the internet, without a firewall.
  machine = {
    name,
    vlans ? [1],
    addresses,
    gateway ? null,
    ports ? [],
  }: {
    virtualisation.interfaces = lib.listToAttrs (map (vlan:
        lib.nameValuePair "port${toString vlan}" {
          inherit vlan;
          assignIP = false;
        })
      vlans);

    networking = {
      useDHCP = false;
      firewall.enable = false;
      interfaces =
        lib.mapAttrs (_: ips: {
          ipv4.addresses =
            map (address: {
              inherit address;
              prefixLength = 24;
            })
            ips;
        })
        addresses;
      defaultGateway = gateway;
    };

    environment.systemPackages = [pkgs.socat pkgs.tcpdump pkgs.iputils pkgs.iperf3];
    systemd.services.answer = lib.mkIf (ports != []) {
      wantedBy = ["multi-user.target"];
      serviceConfig.ExecStart = "${answer} ${name} ${toString ports}";
    };
  };
in
  pkgs.testers.runNixOSTest {
    name = "dns1-network";
    node.specialArgs = {inherit lab;};

    nodes = {
      # Also stands in for everything in the lab that the Asus may forward to.
      guest = machine {
        name = "guest";
        addresses.port1 = [lab.hosts.vermilion lab.hosts.route5];
        gateway = lab.gateway;
        ports = [80 443 2222 9999];
      };

      celadon = machine {
        name = "celadon";
        addresses.port1 = [lab.hosts.celadon];
        gateway = lab.gateway;
        ports = [32372];
      };

      # Has a route to the lab, like our PC.
      pc = lib.mkMerge [
        (machine {
          name = "pc";
          addresses.port1 = ["192.168.50.54"];
          gateway = house.gateway;
          ports = [9999];
        })
        {
          networking.interfaces.port1.ipv4.routes = [
            {
              address = "10.42.0.0";
              prefixLength = 24;
              via = house.address;
            }
          ];
        }
      ];

      web = machine {
        name = "web";
        vlans = [2];
        addresses.port2 = ["${internet}.5"];
        ports = [53 80 853 6881];
      };

      asus = lib.mkMerge [
        (machine {
          name = "asus";
          vlans = [1 2];
          addresses = {
            port1 = [house.gateway];
            port2 = ["${internet}.1"];
          };
        })
        {
          networking.nat = {
            enable = true;
            internalInterfaces = ["port1"];
            externalInterface = "port2";
            forwardPorts =
              map (port: {
                sourcePort = port;
                destination = "${house.address}:${toString port}";
              }) [80 443 32372]
              ++ [
                {
                  sourcePort = 32372;
                  destination = "${house.address}:32372";
                  proto = "udp";
                }
                {
                  sourcePort = 22;
                  destination = "${house.address}:2222";
                }
              ];
          };
        }
      ];

      dns1 = {
        imports = [
          ../hosts/dns1/network.nix
          ../hosts/dns1/services/firewall.nix
          ../hosts/dns1/services/nftables.nix
          ../hosts/dns1/services/shaping.nix
        ];

        # The VM's own eth0 belongs to the test.
        virtualisation.interfaces.cable = {
          vlan = 1;
          assignIP = false;
        };
        systemd.network.networks."10-cable".matchConfig.Name = lib.mkForce "cable";

        # As on the real one, where Pi-hole answers on port 53.
        services.resolved.enable = false;

        environment.systemPackages = [pkgs.iproute2 pkgs.nftables];
        systemd.services.answer = {
          wantedBy = ["multi-user.target"];
          serviceConfig.ExecStart = "${answer} dns1 22 53 80 9100";
        };
      };
    };

    testScript = ''
      import re


      def ask(machine, address, port, kind="TCP"):
          """Who answers, and which address they saw. Empty if nobody does."""
          options = ",connect-timeout=3" if kind == "TCP" else ""
          command = f"echo | timeout 4 socat -T2 -t2 - {kind}:{address}:{port}{options}"
          return machine.execute(f"{command} 2>/dev/null | head -1")[1].strip()


      def check(machine, address, port, expected, kind="TCP"):
          answer = ask(machine, address, port, kind)
          assert answer == expected, f"{machine.name} -> {address}:{port}: {answer!r}"


      start_all()
      for machine in [guest, celadon, pc, web, dns1]:
          machine.wait_for_unit("answer.service")
      dns1.wait_until_succeeds("ping -c1 -W1 ${house.gateway}")
      dns1.wait_until_succeeds("ping -c1 -W1 ${lab.hosts.celadon}")

      with subtest("each address has one owner"):
          for machine, source, address, mac in [
              (pc, "192.168.50.54", "${house.address}", "02:00:C0:A8:32:02"),
              (guest, "${lab.hosts.vermilion}", "${lab.gateway}", "02:00:0A:2A:00:01"),
          ]:
              replies = machine.succeed(f"arping -c3 -I port1 -s {source} {address}")
              assert set(re.findall(r"\[([0-9A-F:]{17})\]", replies)) == {mac}, replies

      with subtest("the lab reaches the internet and the house through dns1"):
          check(celadon, "${internet}.5", 80, "web ${internet}.1")
          check(celadon, "192.168.50.54", 9999, "pc ${house.address}")

      with subtest("the house reaches the lab"):
          check(pc, "${lab.hosts.vermilion}", 9999, "guest 192.168.50.54")

      with subtest("the lab's dns is forced through dns1, except for traefik's"):
          for kind in ["TCP", "UDP"]:
              check(celadon, "${internet}.5", 53, "dns1 ${lab.hosts.celadon}", kind)
              check(guest, "${internet}.5", 53, "web ${internet}.1", kind)
          check(celadon, "${internet}.5", 853, "")

      with subtest("the internet only reaches what we forward"):
          for port in [80, 443]:
              check(web, "${internet}.1", port, "guest ${internet}.5")
          check(web, "${internet}.1", 22, "guest ${internet}.5")
          check(web, "${internet}.1", 32372, "celadon ${internet}.5")
          check(web, "${internet}.1", 32372, "celadon ${internet}.5", "UDP")
          for port in [53, 2222, 9100, 9999]:
              check(web, "${internet}.1", port, "")

      with subtest("the house and the lab see different ports of dns1"):
          for address in ["${house.address}", "${lab.gateway}"]:
              check(pc, address, 22, "dns1 192.168.50.54")
              check(pc, address, 53, "dns1 192.168.50.54")
              check(pc, address, 9100, "")
          check(pc, "${house.address}", 80, "guest 192.168.50.54")
          check(pc, "${lab.gateway}", 80, "")
          for port in [22, 53, 9100]:
              check(celadon, "${lab.gateway}", port, "dns1 ${lab.hosts.celadon}")
          # Pi-hole's page is only for dns1 itself.
          check(celadon, "${lab.gateway}", 80, "")

      with subtest("nobody is told to go around dns1"):
          for machine in [pc, celadon]:
              machine.succeed("timeout 12 tcpdump -nni port1 -w /tmp/icmp icmp >&2 & sleep 2")
          pc.succeed("ping -c4 -i0.3 ${lab.hosts.celadon}")
          celadon.succeed("ping -c4 -i0.3 192.168.50.54")
          for machine in [pc, celadon]:
              machine.wait_until_fails("pgrep tcpdump", timeout=30)
              seen = machine.succeed("tcpdump -nnr /tmp/icmp")
              assert "echo reply" in seen and "redirect" not in seen, seen

      with subtest("torrents go last, whoever connected, and nothing else does"):
          # celadon's own end sees downloads after dns1 marked them, and the Asus sees uploads.
          ends = {
              "down": (celadon, "dst host ${lab.hosts.celadon}"),
              "up": (asus, "src host ${house.address}"),
          }

          def marks(machine, *question):
              """Whether any packet of this connection was marked, per direction."""
              for end, which in ends.values():
                  mark = f"{which} and ip[1] & 0xfc = 0x20"
                  end.succeed(f"timeout 5 tcpdump -nni port1 '{mark}' -w /tmp/marked >&2 & sleep 1")
              assert ask(machine, *question) != ""
              seen = []
              for direction, (end, _) in ends.items():
                  end.wait_until_fails("pgrep tcpdump", timeout=20)
                  if end.succeed("tcpdump -nnr /tmp/marked").strip():
                      seen.append(direction)
              return seen

          assert marks(web, "${internet}.1", 32372) == ["down", "up"]
          assert marks(celadon, "${internet}.5", 6881) == ["down", "up"]
          assert marks(celadon, "${internet}.5", 80) == []

      def check_caps():
          queues = dns1.succeed("tc qdisc show")
          for queue in [
              r"cake .*dev lab root .*bandwidth 100Mbit",
              r"cake .*dev house parent 2:1 .*bandwidth 15Mbit",
          ]:
              assert re.search(queue, queues), queues

      with subtest("a deploy can change its network while it runs"):
          check_caps()
          dns1.succeed("tc qdisc change dev lab root cake bandwidth 10mbit")
          dns1.succeed("tc qdisc change dev house parent 2:1 cake bandwidth 5mbit")
          dns1.succeed("systemctl restart systemd-networkd")
          dns1.succeed("networkctl reconfigure house lab")
          for port in ["house", "lab"]:
              state = f"networkctl status {port} | grep '(configured)'"
              dns1.wait_until_succeeds(state, timeout=30)
          check_caps()
          check(celadon, "${internet}.5", 80, "web ${internet}.1")

      with subtest("the lab's internet is capped both ways, and the house's isn't touched"):
          # The test's switch can't reach our real limits, so try lower ones.
          dns1.succeed("tc qdisc change dev lab root cake bandwidth 10mbit")
          dns1.succeed("tc qdisc change dev house parent 2:1 cake bandwidth 5mbit")
          for server in [web, pc]:
              server.succeed("iperf3 -s -D")
              server.wait_for_open_port(5201)

          def speed(server, options=""):
              result = celadon.succeed(f"iperf3 -c {server} -t 5 -f m {options}")
              return float(re.findall(r"([\d.]+) Mbits/sec", result)[-1])

          down, up = speed("${internet}.5", "-R"), speed("${internet}.5")
          to_house = speed("192.168.50.54")
          speeds = f"{down} down, {up} up, {to_house} to the house"
          assert 5 < down < 11 and up < 5.5 and to_house > 15, speeds
          print(speeds)
    '';
  }
