{pkgs, ...}: let
  version = "12.4";

  patched = pkgs.callPackage ../../../../pkgs/jellyfin {};

  # Only the libraries touched by the patch, the rest comes from the official image.
  patchedLibraries = [
    "Jellyfin.Api.dll"
    "Jellyfin.MediaEncoding.Hls.dll"
    "MediaBrowser.Controller.dll"
  ];
in {
  # The libraries must come from the same release as the image.
  assertions = [
    {
      assertion = pkgs.jellyfin.version == version;
      message = "jellyfin: image is ${version}, but nixpkgs has ${pkgs.jellyfin.version}";
    }
  ];

  # Docker would create these as root, and Jellyfin couldn't write to them.
  systemd.tmpfiles.rules = [
    "d /srv/containers/jellyfin/config 0755 1000 100 -"
    "d /srv/containers/jellyfin/cache 0755 1000 100 -"
  ];

  virtualisation.oci-containers.containers = {
    jellyfin = {
      autoStart = true;
      image = "jellyfin/jellyfin:${version}";
      user = "1000:100";
      ports = [
        "8096:8096/tcp" # HTTP traffic
        "8920:8920/tcp" # HTTPS traffic
        "7359:7359/udp" # Client auto-discovery
      ];
      volumes = [
        # Media library
        "/srv/multimedia/library:/media:ro"
        # Container data
        "/srv/containers/jellyfin/config:/config:rw"
        "/srv/containers/jellyfin/cache:/cache:rw"
      ] ++ map (dll: "${patched}/lib/jellyfin/${dll}:/jellyfin/${dll}:ro") patchedLibraries;
      extraOptions = [
        "--group-add=303"
        "--device=/dev/dri/renderD128:/dev/dri/renderD128"
        "--network=media-stack"
      ];
    };
  };
}
