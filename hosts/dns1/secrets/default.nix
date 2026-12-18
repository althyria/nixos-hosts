{lib, ...}: let
  inherit (import ../vars.nix) wgPeers;
in {
  age.secrets =
    {
      # iwd credential file contents: "[Security]\nPassphrase=<wifi password>"
      wifi-psk.rekeyFile = ./wifi-psk.age;
      wg-private.rekeyFile = ./wg-private.age;
    }
    # One preshared key per WireGuard peer, named wg-psk-<peer>.
    // lib.mapAttrs' (
      name: _:
        lib.nameValuePair "wg-psk-${name}" {rekeyFile = ./wg-psk-${name}.age;}
    )
    wgPeers;
}
