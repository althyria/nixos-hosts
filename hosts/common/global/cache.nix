{
  hostname,
  inputs,
  lib,
  pkgs,
  ...
}: {
  # Cinnabar has already built our x86 hosts, so they copy from there instead of building it again.
  nix.settings = lib.mkIf (hostname != "cinnabar" && pkgs.stdenv.hostPlatform.isx86_64) {
    # A lower number goes first, and cache.nixos.org has 40.
    substituters = ["http://cinnabar.home.arpa:5000?priority=30"];
    trusted-public-keys = [(lib.fileContents "${inputs.self}/keys/cache.pub")];

    # Carry on without it when it's down, which Nix would otherwise wait minutes for.
    connect-timeout = 5;
    fallback = true;
  };
}
