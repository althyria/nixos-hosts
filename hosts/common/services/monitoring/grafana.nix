{
  config,
  lib,
  pkgs,
  ...
}: let
  port = 3000;
  inherit (config.services) loki prometheus;
  dashboards = pkgs.writeTextDir "lab.json" (
    builtins.toJSON (import ./dashboard.nix {inherit lib;})
  );

  # Grafana's own files, and our map next to them.
  staticFiles = pkgs.runCommand "grafana-public" {} ''
    mkdir -p $out/lab
    ln -s ${config.services.grafana.package}/share/grafana/public/* $out
    cp ${./map.svg} $out/lab/map.svg
    ln -s ${import ./sprites.nix {inherit lib pkgs;}}/* $out/lab
  '';
  secretFile = name: "$__file{${config.age.secrets.${name}.path}}";
in {
  services.grafana = {
    enable = true;
    # Otherwise it downloads plugins when it starts, in versions we didn't choose.
    declarativePlugins = [pkgs.grafanaPlugins.loki pkgs.grafanaPlugins.prometheus];

    settings = {
      server = {
        http_addr = "0.0.0.0";
        http_port = port;
        domain = "grafana.althyria.dev";
        root_url = "https://grafana.althyria.dev";
        static_root_path = "${staticFiles}";
      };

      security = {
        secret_key = secretFile "grafana-secret-key";
        # Everyone comes from Authelia, so there's no local admin with a password.
        disable_initial_admin_creation = true;
        cookie_secure = true;
      };

      auth.disable_login_form = true;
      "auth.generic_oauth" = {
        enabled = true;
        name = "Authelia";
        auto_login = true;
        client_id = "grafana";
        client_secret = secretFile "grafana-oauth-secret";
        scopes = "openid profile email groups";
        auth_url = "https://auth.0x3b.sh/api/oidc/authorization";
        token_url = "https://auth.0x3b.sh/api/oidc/token";
        api_url = "https://auth.0x3b.sh/api/oidc/userinfo";
        login_attribute_path = "preferred_username";
        groups_attribute_path = "groups";
        name_attribute_path = "name";
        use_pkce = true;
        auth_style = "InHeader";
        # Logs can hold addresses and names, so nobody else gets in.
        allowed_groups = "grafana-admins";
        role_attribute_path = "contains(groups[*], 'grafana-admins') && 'Admin'";
        role_attribute_strict = true; # Without a role, refuse instead of making them a viewer
      };

      # Our map is a canvas panel, which would otherwise be a plugin that nixpkgs doesn't have.
      "plugin.canvas".as_external = false;

      dashboards.default_home_dashboard_path = "${dashboards}/lab.json";

      # It would tell Grafana about us, and we get updates from nixpkgs.
      analytics = {
        reporting_enabled = false;
        check_for_updates = false;
        check_for_plugin_updates = false;
      };
    };

    provision = {
      enable = true;
      datasources.settings.datasources = [
        {
          name = "Prometheus";
          uid = "prometheus";
          type = "prometheus";
          url = "http://127.0.0.1:${toString prometheus.port}";
          isDefault = true;
        }
        {
          name = "Loki";
          uid = "loki";
          type = "loki";
          url = "http://127.0.0.1:${toString loki.configuration.server.http_listen_port}";
        }
      ];
      dashboards.settings.providers = [
        {
          name = "lab";
          options.path = dashboards;
        }
      ];
    };
  };

  # The closest to Gruvbox that Grafana has. The NixOS option only knows dark and light.
  systemd.services.grafana.environment.GF_USERS_DEFAULT_THEME = "gildedgrove";

  assertions = [
    {
      assertion = lib.versionOlder config.services.grafana.package.version "14";
      message = "Grafana 14 has no canvas panel of its own, so our map needs it as a plugin.";
    }
  ];

  # Traefik reaches us over the LAN.
  networking.firewall.allowedTCPPorts = [port];
}
