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
    # Hides internal services from the internet, a 404 gives nothing away.
    lan-only.ipAllowList = {
      sourceRange = trustedIPs;
      rejectStatusCode = 404;
    };

    # Asks Authelia whether someone is logged in. No site uses it yet, it's for services without a
    # login of their own.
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

    # Blocks what CrowdSec flags, and everything if CrowdSec is down.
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
