{config, ...}: let
  port = 5000;
in {
  # Serves everything in this host's Nix store, signed, so our other hosts can copy it.
  services.harmonia.cache = {
    enable = true;
    signKeyPaths = [config.age.secrets.cache-key.path];
    settings.bind = "[::]:${toString port}";
  };

  networking.firewall.allowedTCPPorts = [port];
}
