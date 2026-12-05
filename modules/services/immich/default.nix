{config, ...}: {
  services.immich = {
    enable = true;
    host = "10.42.0.41";
    port = 2283;
    openFirewall = true;
    mediaLocation = "/var/lib/immich";

    machine-learning.enable = false;

    settings = {
      server.externalDomain = "https://img.0x3b.sh";
      machineLearning.enabled = false;

      backup.database = {
        enabled = true;
        cronExpression = "0 02 * * *";
        keepLastAmount = 14;
      };

      passwordLogin.enabled = true; # set false only after OAuth works
      oauth = {
        enabled = true;
        issuerUrl = "https://auth.0x3b.sh";
        clientId = "immich";
        clientSecret._secret = config.age.secrets.immich-oauth-secret.path;
        scope = "openid profile email";
        tokenEndpointAuthMethod = "client_secret_post";
        signingAlgorithm = "RS256";
        profileSigningAlgorithm = "RS256";
        buttonText = "Login with Authelia";
        autoRegister = true;
        autoLaunch = false;
        mobileOverrideEnabled = false;
      };
    };
  };
}
