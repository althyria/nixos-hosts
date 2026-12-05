{config, hostDir, ...}: {
  # OpenGist service configuration
  virtualisation.oci-containers.containers = {
    opengist = {
      image = "ghcr.io/thomiceli/opengist:1.16.0";
      ports = [
        "6157:6157"
      ];
      volumes = [
        "/var/lib/opengist:/opengist"
      ];
      # Environment variables for OpenGist
      environment = {
        PUID = "1000";
        PGID = "100";
        # Custom OpenGist configuration
        OG_CUSTOM_LOGO = "pikachu.png";
        OG_CUSTOM_FAVICON = "pokeball.png";
        OG_CUSTOM_NAME = "PokeGist";
        # Disable SSH Git support
        OG_SSH_GIT_ENABLED = "false";

        # Authelia
        OG_EXTERNAL_URL = "https://gist.0x3b.sh";
        OG_OIDC_PROVIDER_NAME = "Authelia";
        OG_OIDC_CLIENT_KEY = "opengist";
        OG_OIDC_DISCOVERY_URL = "https://auth.0x3b.sh/.well-known/openid-configuration";
      };
      environmentFiles = [
        config.age.secrets.opengist-oauth-secret.path
      ];
    };
  };

  #
  systemd.tmpfiles.rules = [
    "d /var/lib/opengist 0755 root root -"
    "d /var/lib/opengist/custom 0755 root root -"
    "C+ /var/lib/opengist/custom/pikachu.png 0644 root root - ${./assets/pikachu.png}"
    "C+ /var/lib/opengist/custom/pokeball.png 0644 root root - ${./assets/pokeball.png}"
  ];
}
