{...}: {
  age.secrets = {
    # Written as OIDC_CLIENT_SECRET=<secret>. Authelia has its hash, so change both together.
    mealie-oauth-secret.rekeyFile = ./mealie-oauth-secret.age;
  };
}
