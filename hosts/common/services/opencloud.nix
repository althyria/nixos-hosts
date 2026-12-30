{
  pkgs,
  lab,
  hostname,
  ...
}: {
  services.opencloud = {
    enable = true;
    package = pkgs.opencloud;
    url = "https://bin.0x3b.sh";
    address = lab.hosts.${hostname};
    port = 9200;
    stateDir = "/var/lib/opencloud";

    environment = {
      OC_INSECURE = "true";
      PROXY_TLS = "false";
      # Its own choice is 9100, where every host shares its metrics.
      WEB_HTTP_ADDR = "127.0.0.1:9099";
      OC_OIDC_ISSUER = "https://auth.0x3b.sh";
      OC_EXCLUDE_RUN_SERVICES = "idp";
      PROXY_OIDC_ACCESS_TOKEN_VERIFY_METHOD = "jwt";
      PROXY_OIDC_REWRITE_WELLKNOWN = "true";
      PROXY_AUTOPROVISION_ACCOUNTS = "true";
      PROXY_AUTOPROVISION_CLAIM_USERNAME = "preferred_username";
      PROXY_AUTOPROVISION_CLAIM_EMAIL = "email";
      PROXY_AUTOPROVISION_CLAIM_DISPLAYNAME = "name";
      PROXY_AUTOPROVISION_CLAIM_GROUPS = "groups";
      PROXY_ROLE_ASSIGNMENT_DRIVER = "oidc";
      GRAPH_ASSIGN_DEFAULT_USER_ROLE = "false";
      PROXY_CSP_CONFIG_FILE_LOCATION = "/etc/opencloud/csp.yaml";
      WEBFINGER_WEB_OIDC_CLIENT_ID = "opencloud";
      WEBFINGER_WEB_OIDC_CLIENT_SCOPES = "openid profile email groups offline_access";
      WEBFINGER_ANDROID_OIDC_CLIENT_ID = "opencloud-android";
      WEBFINGER_ANDROID_OIDC_CLIENT_SCOPES = "openid profile email groups offline_access";
    };

    settings = {
      proxy.role_assignment = {
        driver = "oidc";
        oidc_role_mapper = {
          role_claim = "groups";
          role_mapping = [
            {
              role_name = "admin";
              claim_value = "opencloud-admins";
            }
            {
              role_name = "user";
              claim_value = "opencloud-users";
            }
          ];
        };
      };

      csp.directives = {
        child-src = ["'self'"];
        connect-src = [
          "'self'"
          "blob:"
          "https://auth.0x3b.sh"
          "https://raw.githubusercontent.com/opencloud-eu/awesome-apps/"
          "https://update.opencloud.eu/"
        ];
        default-src = ["'none'"];
        font-src = ["'self'"];
        frame-ancestors = ["'self'"];
        frame-src = ["'self'" "blob:" "https://auth.0x3b.sh"];
        img-src = [
          "'self'"
          "data:"
          "blob:"
          "https://raw.githubusercontent.com/opencloud-eu/awesome-apps/"
        ];
        manifest-src = ["'self'"];
        media-src = ["'self'"];
        object-src = ["'self'" "blob:"];
        script-src = ["'self'" "'unsafe-inline'" "https://auth.0x3b.sh"];
        style-src = ["'self'" "'unsafe-inline'"];
        worker-src = ["'self'" "blob:"];
      };
    };
  };

  # A deploy that breaks OpenCloud is rolled back.
  services.pull-deploy.healthUrls = ["http://${lab.hosts.${hostname}}:9200/healthz"];

  # Traefik reaches us over the LAN.
  networking.firewall.allowedTCPPorts = [9200];
}
