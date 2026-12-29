{
  lib,
  pkgs,
  config,
  inputs,
  ...
}: let
  inherit (config.services.crowdsec) name settings enrollKeyFile;

  # Every log line needs these two to reach a scenario, but no collection pulls them in.
  parsers = [
    "crowdsecurity/syslog-logs"
    "crowdsecurity/dateparse-enrich"
  ];

  collections = [
    "LePresidente/authelia"
    "crowdsecurity/traefik"
    "crowdsecurity/http-cve"
    "crowdsecurity/base-http-scenarios"
    "crowdsecurity/appsec-virtual-patching"
    "crowdsecurity/appsec-generic-rules"
  ];
in {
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

  systemd.services.crowdsec = {
    # Traefik blocks everything while we're down, so never give up on restarting.
    startLimitIntervalSec = 0;

    serviceConfig = {
      RestartSec = "10s";
      # A first start downloads every collection, which can outlast the default 90s.
      TimeoutStartSec = "5min";
      LoadCredential = [
        "bouncer-key:${config.age.secrets.crowdsec-bouncer-key.path}"
      ];

      # Replaces the upstream setup script, which won't start without the hub.
      ExecStartPre = lib.mkForce [
        (pkgs.writeShellScript "crowdsec-setup" ''
          set -eu
          set -o pipefail

          # Register with the local and central API on first start.
          if [ ! -s "${settings.api.client.credentials_path}" ]; then
            cscli machines add "${name}" --auto
          fi

          if ! grep -q password "${settings.api.server.online_client.credentials_path}"; then
            cscli capi register
          fi

          # An outdated hub index beats not starting at all.
          timeout 20 cscli hub update || echo "hub update failed, using the existing index"

          if [ ! -e "${settings.api.server.console_path}" ]; then
            timeout 20 cscli console enroll "$(cat "${enrollKeyFile}")" --name "${name}" \
              || echo "console enrollment failed, retrying on next start"
          fi

          if ! cscli bouncers list -o raw | grep "^traefik-bouncer," > /dev/null; then
            cscli bouncers add "traefik-bouncer" \
              --key "$(cat "$CREDENTIALS_DIRECTORY/bouncer-key")"
          fi

          for parser in ${lib.escapeShellArgs parsers}; do
            if ! cscli parsers list -o raw | grep "^$parser," > /dev/null; then
              cscli parsers install "$parser"
            fi
          done

          for collection in ${lib.escapeShellArgs collections}; do
            if ! cscli collections list -o raw | grep "^$collection," > /dev/null; then
              cscli collections install "$collection"
            fi
          done
        '')
      ];
    };
  };
}
