{
  config,
  lab,
  ...
}: let
  trustedIPs = [
    "127.0.0.1/32"
    lab.subnets.lab
    lab.subnets.wireguard
    lab.subnets.house
  ];
in {
  services.traefik.dynamicConfigOptions.http.middlewares = {
    # LAN only whitelist for internal services
    lan-only.ipAllowList = {
      sourceRange = trustedIPs;
      rejectStatusCode = 404;
    };

    # Authentication
    authelia.forwardAuth = {
      address = "http://127.0.0.1:9091/api/authz/forward-auth";
      trustForwardHeader = true;
      authResponseHeaders = [
        "Remote-User"
        "Remote-Groups"
        "Remote-Email"
        "Remote-Name"
      ];
    };

    # Intrusion Prevention System
    crowdsec.plugin.crowdsec-bouncer = {
      enabled = true;
      crowdsecMode = "live";
      defaultDecisionSeconds = 60;

      crowdsecLapiScheme = "http";
      crowdsecLapiHost = "127.0.0.1:8080";
      crowdsecLapiKeyFile = config.age.secrets.crowdsec-bouncer-key.path;

      crowdsecAppsecEnabled = true;
      crowdsecAppsecHost = "127.0.0.1:7422";
      crowdsecAppsecFailureBlock = true;
      crowdsecAppsecUnreachableBlock = true;

      clientTrustedIPs = trustedIPs;
    };
  };
}
