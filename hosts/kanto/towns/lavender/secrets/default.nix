{...}: {
  age.secrets = {
    # Anyone who has these addresses can post in our channels.
    discord-webhook.rekeyFile = ./discord-webhook.age;
    security-webhook.rekeyFile = ./security-webhook.age;
    tarpit-webhook.rekeyFile = ./tarpit-webhook.age;

    # Authelia has its hash, so change both together.
    grafana-oauth-secret = {
      rekeyFile = ./grafana-oauth-secret.age;
      owner = "grafana";
    };

    grafana-secret-key = {
      rekeyFile = ./grafana-secret-key.age;
      owner = "grafana";
      generator.script = "hex";
    };
  };
}
