{pkgs, ...}: {
  imports = [
    ./jellyfin.nix
    ./navidrome.nix
    ./qbittorrent.nix
    ./servarr.nix
    ./watching.nix
  ];

  # Containers on their own network can find each other by name.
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
