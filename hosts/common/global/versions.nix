{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (config) services;

  # Where each project publishes its security advisories on GitHub.
  repositories = {
    alertmanager = "prometheus/alertmanager";
    authelia = "authelia/authelia";
    bazarr = "morpheus65535/bazarr";
    crowdsec = "crowdsecurity/crowdsec";
    endlessh = "shizunge/endlessh-go";
    glance = "glanceapp/glance";
    grafana = "grafana/grafana";
    immich = "immich-app/immich";
    jellyfin = "jellyfin/jellyfin";
    lidarr = "Lidarr/Lidarr";
    loki = "grafana/loki";
    mealie = "mealie-recipes/mealie";
    navidrome = "navidrome/navidrome";
    opencloud = "opencloud-eu/opencloud";
    opengist = "thomiceli/opengist";
    pihole = "pi-hole/FTL";
    prometheus = "prometheus/prometheus";
    prowlarr = "Prowlarr/Prowlarr";
    qbittorrent = "qbittorrent/qBittorrent";
    radarr = "Radarr/Radarr";
    seerr = "seerr-team/seerr";
    sonarr = "Sonarr/Sonarr";
    traefik = "traefik/traefik";
    unbound = "NLnetLabs/unbound";
    vaultwarden = "dani-garcia/vaultwarden";
  };

  native = {
    inherit (services) crowdsec glance grafana immich loki mealie opencloud opengist prometheus;
    inherit (services) traefik unbound vaultwarden;
    inherit (services.prometheus) alertmanager;
    authelia = services.authelia.instances.main or {enable = false;};
    endlessh = services.endlessh-go;
    pihole = services.pihole-ftl;
  };

  nativeVersions =
    lib.mapAttrs (_: service: service.package.version)
    (lib.filterAttrs (_: service: service.enable) native);

  # hotio puts the name of its channel before the version.
  versionOf = image: lib.removePrefix "release-" (lib.last (lib.splitString ":" image));

  containerVersions =
    lib.mapAttrs (_: container: versionOf container.image)
    config.virtualisation.oci-containers.containers;

  metric = service: version: let
    repository = repositories.${service};
  in ''
    service_version_info{service="${service}",version="${version}",repository="${repository}"} 1
  '';

  metrics = pkgs.writeTextDir "versions.prom" (
    lib.concatStrings (lib.mapAttrsToList metric (nativeVersions // containerVersions))
  );
in {
  # For the pull request of our weekly update.
  system.build.versions =
    nativeVersions
    // containerVersions
    // lib.optionalAttrs (!config.boot.isContainer) {
      linux = config.boot.kernelPackages.kernel.version;
    };

  # Tells lavender which versions really run here, so it can look for security holes in them.
  services.prometheus.exporters.node.extraFlags = ["--collector.textfile.directory=${metrics}"];
}
