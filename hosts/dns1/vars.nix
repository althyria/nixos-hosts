# Shared values for dns1, imported by the modules that need them.
rec {
  # dns1 on the house LAN, over WiFi with a static address.
  house = {
    address = "192.168.50.2";
    gateway = "192.168.50.1"; # The Asus
  };

  # iwd names a network's credential file after it. It prefers 5 GHz, as 2.4 GHz only manages about
  # 50 Mbit/s, and falls back to the other if that's gone. Both have the same password.
  wifiSsids = ["ASUS_78_5G" "ASUS_78"];

  # WireGuard: the Pi is .1, each peer gets one fixed address. A peer's ip is
  # both the only source we accept from it and the only route we send to it.
  #
  # Adding a peer:
  #   1. on the device: wg genkey | tee priv | wg pubkey, add the pubkey here
  #   2. just secrets, which generates its preshared key in secrets/wg-psk-<name>.age
  #   3. client config: Endpoint = <house public IP>:51820, DNS = 10.42.0.1,
  #      AllowedIPs = 10.42.0.0/24, 10.161.158.0/24 (or 0.0.0.0/0 for full tunnel),
  #      PersistentKeepalive = 25
  wgSubnet = (import ../../lab.nix).wireguardPrefix;
  wgPeers = {
    # phone = { ip = "${wgSubnet}.3"; publicKey = "CHANGEME"; };
    # laptop = { ip = "${wgSubnet}.4"; publicKey = "CHANGEME"; };
  };
}
