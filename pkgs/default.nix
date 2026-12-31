# Our own packages, built with `nix build .#<name>`.
pkgs: {
  # The version our modpack is made for.
  forge-server = pkgs.callPackage ./forge-server {};

  # Its own name, so it's clear where we use the patched one.
  jellyfin-patched = pkgs.callPackage ./jellyfin {};

  # Our weekly update, run by .forgejo/workflows/update.yml.
  propose-update = pkgs.callPackage ./propose-update {};

  # OpenTofu with the plugin for Proxmox, used by `just tofu`.
  tofu = pkgs.opentofu.withPlugins (plugins: [plugins.bpg_proxmox]);
}
