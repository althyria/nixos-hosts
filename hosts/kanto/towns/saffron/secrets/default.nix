{...}: {
  age.secrets = {
    # Read by systemd, before it switches to Opengist's user.
    opengist-oauth-secret.rekeyFile = ./opengist-oauth-secret.age;
  };
}
