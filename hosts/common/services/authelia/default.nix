{config, ...}: {
  users.users.authelia = {
    group = "authelia";
    isSystemUser = true;
  };
  users.groups.authelia = {};

  services.authelia.instances."main" = {
    enable = true;
    user = "authelia";
    group = "authelia";

    secrets = {
      storageEncryptionKeyFile = config.age.secrets.authelia-storage-key.path;
      jwtSecretFile = config.age.secrets.authelia-jwt_secret.path;
      sessionSecretFile = config.age.secrets.authelia-session_secret.path;
      oidcHmacSecretFile = config.age.secrets.authelia-oidc_hmac.path;
      oidcIssuerPrivateKeyFile = config.age.secrets.authelia-oidc_key.path;
    };

    settings = {
      theme = "light";
      server.address = "tcp://127.0.0.1:9091";
      server.asset_path = ./assets;

      authentication_backend.file.path = "/var/lib/authelia-main/users_database.yml";

      access_control = {
        default_policy = "deny";
        rules = [
          {
            domain = "*.0x3b.sh";
            policy = "deny";
          }
        ];
      };

      session.cookies = [
        {
          domain = "0x3b.sh";
          authelia_url = "https://auth.0x3b.sh";
          default_redirection_url = "https://git.0x3b.sh";
          expiration = "1h";
          inactivity = "15m";
          remember_me = "1M";
        }
      ];

      storage.local.path = "/var/lib/authelia-main/db.sqlite3";
      notifier = {
        disable_startup_check = true; # Logging in has to work without mail too
        smtp = {
          address = "smtp://route7.home.arpa:25";
          sender = "Authelia <admin@althyria.dev>";
          disable_require_tls = true; # It's only inside the lab
        };
      };

      identity_providers.oidc = {
        cors = {
          endpoints = [
            "authorization"
            "token"
            "revocation"
            "introspection"
            "userinfo"
          ];
          allowed_origins = [
            "https://bin.0x3b.sh"
          ];
        };

        clients = [
          {
            client_id = "forgejo";
            client_name = "Forgejo";
            client_secret = "$pbkdf2-sha512$310000$o8TgSYHlette8pIM0/X8gA$p0NSOe3bHrk8NzBUIRp.RTVy2xA8D8giJJtZ/1Io/CBrI.ZXhS/ujxu8aIu2cxHGjFfxlHat1dOvsmsbz7Tr6Q"; # hash only
            public = false;
            authorization_policy = "two_factor";
            redirect_uris = ["https://git.0x3b.sh/user/oauth2/authelia/callback"];
            scopes = ["openid" "email" "profile" "groups"];
          }
          {
            client_id = "opengist";
            client_name = "Opengist";
            client_secret = "$pbkdf2-sha512$310000$C3wjtnJLXp5hzk8bik4CTg$n0VBhblDkV5JcEfBr87wLCRUS1cJaANk1OOrN6sRI6j2ME5sGcWybKNt7DhJfhfd49civNJZa9Ao7WC0SmWOjg";
            public = false;
            authorization_policy = "two_factor";
            token_endpoint_auth_method = "client_secret_post";
            redirect_uris = ["https://gist.0x3b.sh/oauth/openid-connect/callback"];
            scopes = ["openid" "email" "profile" "groups"];
          }

          {
            client_id = "opencloud";
            client_name = "openCloud";
            public = true;
            authorization_policy = "two_factor";
            require_pkce = true;
            pkce_challenge_method = "S256";
            scopes = ["openid" "offline_access" "groups" "profile" "email"];
            redirect_uris = [
              "https://bin.0x3b.sh/"
              "https://bin.0x3b.sh/oidc-callback.html"
              "https://bin.0x3b.sh/oidc-silent-redirect.html"
            ];
            response_types = ["code"];
            grant_types = ["authorization_code" "refresh_token"];
            access_token_signed_response_alg = "RS256";
            userinfo_signed_response_alg = "none";
            token_endpoint_auth_method = "none";
          }

          {
            client_id = "opencloud-android";
            client_name = "openCloud";
            public = true;
            authorization_policy = "two_factor";
            require_pkce = true;
            pkce_challenge_method = "S256";
            scopes = ["openid" "offline_access" "groups" "profile" "email"];
            redirect_uris = ["oc://android.opencloud.eu"];
            response_types = ["code"];
            grant_types = ["authorization_code" "refresh_token"];
            access_token_signed_response_alg = "RS256";
            userinfo_signed_response_alg = "none";
            token_endpoint_auth_method = "none";
          }

          {
            client_id = "immich";
            client_name = "Immich";
            client_secret = "$pbkdf2-sha512$310000$8wzaf7GnGHwMN8XjRyMUKg$VfzHMJyEX2zja1VvvL/Q0LWcAkQ9AGgbDHDjYCSLFhv586PyUZJJkoJ6IVqi/HW15BD1NKYsaJlSlFe15pJOvw";
            public = false;
            authorization_policy = "two_factor";
            redirect_uris = [
              "https://img.0x3b.sh/auth/login"
              "https://img.0x3b.sh/user-settings"
              "app.immich:///oauth-callback" # Mobile app
            ];
            scopes = ["openid" "profile" "email"];
            response_types = ["code"];
            grant_types = ["authorization_code"];
            id_token_signed_response_alg = "RS256";
            userinfo_signed_response_alg = "RS256";
            token_endpoint_auth_method = "client_secret_post";
          }

          {
            client_id = "grafana";
            client_name = "Grafana";
            client_secret = "$pbkdf2-sha512$310000$pMuLT1UO4ukW9bLFFjLbDQ$9CUS9SNUXEuOGaoQLyUzLrQbcVQBO5jfoJGi.UCByQ4CmADWDAEcMKhY6vLKN/JEr3bDpWD1GKSP8vHH/evuhw";
            public = false;
            authorization_policy = "two_factor";
            require_pkce = true;
            pkce_challenge_method = "S256";
            redirect_uris = ["https://grafana.althyria.dev/login/generic_oauth"];
            scopes = ["openid" "profile" "email" "groups"];
            response_types = ["code"];
            grant_types = ["authorization_code"];
            token_endpoint_auth_method = "client_secret_basic";
          }

          {
            client_id = "mealie";
            client_name = "Mealie";
            client_secret = "$pbkdf2-sha512$310000$LDAByz3vXnS9b4SZlFL7jw$AS9/nzBsoNG1kTwoajvemtYHucVpdx.3Bhrx88MyLdYv/3cCiJincZU7BZ5IUq8yJvemeski0RjFPR/d9FAgcg";
            public = false;
            authorization_policy = "two_factor";
            require_pkce = true;
            pkce_challenge_method = "S256";
            redirect_uris = ["https://mealie.althyria.dev/login"];
            scopes = ["openid" "profile" "email" "groups"];
            response_types = ["code"];
            grant_types = ["authorization_code"];
            token_endpoint_auth_method = "client_secret_basic";
          }

          {
            client_id = "vaultwarden";
            client_name = "Vaultwarden";
            client_secret = "$pbkdf2-sha512$310000$HgBrbr6Qzjs7SwrZLAcojA$xhJm3gQHVZB4vkt4xFX6X0JT1msUjWK0jWzaOnLChp7cGdyhTdo95OAtNGA8r2bmMBTHL7oQJ/mHftFkTfXKvw";
            public = false;
            authorization_policy = "two_factor";
            require_pkce = true;
            pkce_challenge_method = "S256";
            redirect_uris = ["https://vault.0x3b.sh/identity/connect/oidc-signin"];
            scopes = ["openid" "offline_access" "profile" "email"];
            response_types = ["code"];
            grant_types = ["authorization_code" "refresh_token"];
          }
        ];
      };

      webauthn = {
        enable_passkey_login = true;
        display_name = "0x3b";
        selection_criteria = {
          attachment = "cross-platform"; # Physical keys, like a YubiKey
          discoverability = "required"; # Makes a real passkey
          user_verification = "required"; # The key must ask for its PIN
        };
        experimental_enable_passkey_uv_two_factors = true;
      };
    };
  };
}
