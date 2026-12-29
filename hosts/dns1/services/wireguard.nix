{
  config,
  lib,
  ...
}: let
  inherit (import ../vars.nix) wgSubnet wgPeers;
in {
  # Remote access into the lab, replaces PiVPN.
  networking.wireguard.interfaces.wg0 = {
    ips = ["${wgSubnet}.1/24"];
    listenPort = 51820;
    privateKeyFile = config.age.secrets.wg-private.path;

    # Each peer gets a single address and its own preshared key.
    peers =
      lib.mapAttrsToList (name: p: {
        publicKey = p.publicKey;
        allowedIPs = ["${p.ip}/32"];
        presharedKeyFile = config.age.secrets."wg-psk-${name}".path;
      })
      wgPeers;
  };
}
