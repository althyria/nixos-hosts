{lab, ...}: let
  inherit (import ../vars.nix) house;
  traefik = lab.hosts.vermilion;
in {
  # NAT and forwarding between the house LAN, the lab and the VPN.
  networking.nftables = {
    enable = true;

    tables = {
      lab-nat = {
        family = "ip";
        content = ''
          chain prerouting {
            type nat hook prerouting priority dstnat; policy accept;

            # Upstream forwards WAN 80/443 to the Pi's house address; hand them to Traefik
            iifname "wlan0" ip daddr ${house.address} tcp dport { 80, 443 } dnat to ${traefik}

            # Same for qBittorrent's peer port, which lives on celadon
            iifname "wlan0" ip daddr ${house.address} meta l4proto { tcp, udp } \
              th dport 32372 dnat to ${lab.hosts.celadon}

            # The Asus sends SSH from the internet to 2222, so it ends up in the tarpit.
            iifname "wlan0" ip daddr ${house.address} tcp dport 2222 dnat to ${lab.hosts.route5}

            # Force lab DNS through Pi-hole. Traefik is exempt so its DNS-01
            # checks can reach the public resolvers it is configured with.
            iifname "eth0" ip saddr != ${traefik} ip daddr != ${lab.gateway} \
              meta l4proto { tcp, udp } th dport 53 dnat to ${lab.gateway}
          }

          chain postrouting {
            type nat hook postrouting priority srcnat; policy accept;
            iifname { "eth0", "wg0" } oifname "wlan0" masquerade
          }
        '';
      };

      lab-fw = {
        family = "inet";
        content = ''
          # Forwarding is still open, as it is today. Block DNS-over-TLS from the lab.
          # Tighten later: policy drop + explicit allows
          # (house -> lab, wg0 -> lab, lab -> wlan0).
          chain forward {
            type filter hook forward priority filter; policy accept;
            iifname "eth0" tcp dport 853 drop
            iifname "eth0" udp dport 853 drop
          }
        '';
      };
    };
  };
}
