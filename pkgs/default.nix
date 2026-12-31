# Our own packages, built with `nix build .#<name>`.
pkgs: {
  # Its own name, so it's clear where we use the patched one.
  jellyfin-patched = pkgs.callPackage ./jellyfin {};

  # Our weekly update, run by .forgejo/workflows/update.yml.
  propose-update = pkgs.callPackage ./propose-update {};
}
