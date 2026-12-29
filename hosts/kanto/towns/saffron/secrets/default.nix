{...}: {
  age.secrets = {
    forgejo-dbpassword = {
      rekeyFile = ./forgejo-dbpassword.age;
      owner = "forgejo";
      group = "forgejo";
    };

    # Read by systemd, before it switches to Opengist's user.
    opengist-oauth-secret.rekeyFile = ./opengist-oauth-secret.age;
  };
}
