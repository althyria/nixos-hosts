{config, ...}: {
  services.traefik.dynamicConfigOptions.http.middlewares = {
    # LAN only whitelist for internal services
    lan-only.ipAllowList = {
      sourceRange = [
        "127.0.0.1/32"
        "10.42.0.0/24" # lab
        "10.161.158.0/24" # WireGuard
        "192.168.50.0/24" # house
      ];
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

      clientTrustedIPs = [
        "127.0.0.1/32"
        "10.42.0.0/24" # lab
        "10.161.158.0/24" # WireGuard
        "192.168.50.0/24" # house
      ];
    };
  };
}
