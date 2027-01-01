{config, ...}: {
  services.mealie = {
    enable = true;
    settings = {
      BASE_URL = "https://mealie.althyria.dev";
      TZ = config.time.timeZone;
      # New people need an invitation from us.
      ALLOW_SIGNUP = false;
      # Stay logged in for 30 days, as nobody wants to type a password while cooking.
      TOKEN_TIME = 720;

      SMTP_HOST = "route7.home.arpa";
      SMTP_PORT = 25;
      SMTP_AUTH_STRATEGY = "NONE";
      SMTP_FROM_NAME = "Mealie";
      SMTP_FROM_EMAIL = "admin@althyria.dev";

      # We log in with Authelia, everyone else with the account they were invited to.
      OIDC_AUTH_ENABLED = true;
      OIDC_PROVIDER_NAME = "Authelia";
      OIDC_CLIENT_ID = "mealie";
      OIDC_CONFIGURATION_URL = "https://auth.0x3b.sh/.well-known/openid-configuration";
      OIDC_ADMIN_GROUP = "mealie-admins";
      OIDC_REMEMBER_ME = true;
    };
    credentialsFile = config.age.secrets.mealie-oauth-secret.path;
  };

  # A deploy that breaks our recipes is rolled back.
  services.pull-deploy.healthUrls = [
    "http://127.0.0.1:${toString config.services.mealie.port}/api/app/about"
  ];

  # Traefik reaches us over the LAN.
  networking.firewall.allowedTCPPorts = [config.services.mealie.port];
}
