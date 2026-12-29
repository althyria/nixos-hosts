{config, hostDir, ...}: {
  # Podman would create this as root, and OpenGist couldn't write to it.
  systemd.tmpfiles.rules = ["d /var/lib/opengist 0755 1000 100 -"];

  # OpenGist service configuration
  virtualisation.oci-containers.containers = {
    opengist = {
      image = "ghcr.io/thomiceli/opengist:1.16.0";
      user = "1000:100";
      ports = [
        "6157:6157"
      ];
      volumes = [
        "/var/lib/opengist:/opengist"
        # Custom logo and favicon
        "${./assets}:/opengist/custom:ro"
      ];
      # Environment variables for OpenGist
      environment = {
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
}
