{config, ...}: {
  services.opengist = {
    enable = true;
    # Traefik reaches us over the LAN.
    address = "0.0.0.0";
    openFirewall = true;

    # Custom logo and favicon
    customDir = ./assets;

    environment = {
      # Branding
      OG_CUSTOM_LOGO = "pikachu.png";
      OG_CUSTOM_FAVICON = "pokeball.png";
      OG_CUSTOM_NAME = "PokeGist";
      # Git over HTTPS only
      OG_SSH_GIT_ENABLED = "false";

      # Authelia
      OG_EXTERNAL_URL = "https://gist.0x3b.sh";
      OG_OIDC_PROVIDER_NAME = "Authelia";
      OG_OIDC_CLIENT_KEY = "opengist";
      OG_OIDC_DISCOVERY_URL = "https://auth.0x3b.sh/.well-known/openid-configuration";
    };

    environmentFile = config.age.secrets.opengist-oauth-secret.path;
  };

  # A deploy that breaks Opengist is rolled back.
  services.pull-deploy.healthUrls = [
    "http://127.0.0.1:${toString config.services.opengist.port}/healthcheck"
  ];
}
