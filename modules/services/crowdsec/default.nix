{
  pkgs,
  config,
  inputs,
  ...
}: {
  imports = [
    inputs.crowdsec.nixosModules.crowdsec
  ];

  nixpkgs.overlays = [
    inputs.crowdsec.overlays.default
  ];

  disabledModules = [
    "services/security/crowdsec"
  ];

  services.crowdsec = {
    enable = true;
    name = "vermilion";
    package = inputs.crowdsec.packages."x86_64-linux".crowdsec;

    allowLocalJournalAccess = true;
    enrollKeyFile = config.age.secrets.crowdsec-enroll-key.path;
    settings = {
      api.client = {
        credentials_path = "/var/lib/crowdsec/local_api_credentials.yaml";
      };
      api.server = {
        listen_uri = "127.0.0.1:8080";
        online_client = {
          credentials_path = "/var/lib/crowdsec/online_api_credentials.yaml";
        };
      };
      crowdsec_service.acquisition_dir = ./acquis.d;
    };
  };

  systemd.services.crowdsec.serviceConfig = {
    LoadCredential = [
      "bouncer-key:${config.age.secrets.crowdsec-bouncer-key.path}"
    ];
    ExecStartPre = let
      bouncer = pkgs.writeShellScript "register-bouncer" ''
        set -eu
        set -o pipefail
        cscli hub update

        if ! cscli bouncers list | grep -q "traefik-bouncer"; then
          cscli bouncers add "traefik-bouncer" \
            --key "$(cat "$CREDENTIALS_DIRECTORY/bouncer-key")"
        fi
      '';
      install-scenario = pkgs.writeShellScript "install-scenraio" ''
        set -eu
        set -o pipefail
        cscli hub update

        if ! cscli collections list | grep -q "LePresidente/authelia"; then
          cscli collections install "LePresidente/authelia"
        fi

        if ! cscli collections list | grep -q "crowdsecurity/traefik"; then
          cscli collections install "crowdsecurity/traefik"
        fi

        if ! cscli collections list | grep -q "crowdsecurity/http-cve"; then
          cscli collections install "crowdsecurity/http-cve"
        fi

        if ! cscli collections list | grep -q "crowdsecurity/base-http-scenarios"; then
          cscli collections install "crowdsecurity/base-http-scenarios"
        fi

        if ! cscli collections list | grep -q "crowdsecurity/appsec-virtual-patching"; then
          cscli collections install "crowdsecurity/appsec-virtual-patching"
        fi

        if ! cscli collections list | grep -q "crowdsecurity/appsec-generic-rules"; then
          cscli collections install "crowdsecurity/appsec-generic-rules"
        fi
      '';
    in [
      "${bouncer}"
      "${install-scenario}"
    ];
  };
}
