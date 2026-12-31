{config, ...}: {
  services.vaultwarden = {
    enable = true;
    dbBackend = "sqlite";
    environmentFile = config.age.secrets.vaultwarden-env.path;
    config = {
      DOMAIN = "https://vault.0x3b.sh";
      ROCKET_ADDRESS = "0.0.0.0";
      ROCKET_PORT = 8222;
      SMTP_HOST = "route7.home.arpa";
      SMTP_PORT = 25;
      SMTP_SECURITY = "off";
      SMTP_FROM = "admin@althyria.dev";
      SMTP_FROM_NAME = "Vaultwarden";
      SIGNUPS_ALLOWED = false;
      INVITATIONS_ALLOWED = false;
      SSO_ENABLED = true;
      SSO_SIGNUPS_ALLOWED = false; # Authelia users need an existing account
      SSO_ONLY = false; # Keep the master password login for now
      SSO_AUTHORITY = "https://auth.0x3b.sh";
      SSO_SCOPES = "profile email offline_access";
      SSO_PKCE = true;
      SSO_CLIENT_ID = "vaultwarden";
    };
  };

  # A deploy that breaks the vault is rolled back.
  services.pull-deploy.healthUrls = ["http://127.0.0.1:8222/alive"];

  # Traefik reaches us over the LAN.
  networking.firewall.allowedTCPPorts = [8222];
}
