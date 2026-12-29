{pkgs, ...}: {
  imports = [
    ./jellyfin.nix
    ./lidarr.nix
    ./navidrome.nix
    ./prowlarr.nix
    ./qbittorrent.nix
    ./radarr.nix
    ./sonarr.nix
  ];

  # Create network for our media-stack.
  systemd.services.init-media-stack-network = {
    description = "Create media-stack docker network";
    after = ["network.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.docker}/bin/docker network create media-stack || true
    '';
  };
}
