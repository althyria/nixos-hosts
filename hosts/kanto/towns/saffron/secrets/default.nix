{...}: {
  age.secrets = {
    forgejo-dbpassword = {
      rekeyFile = ./forgejo-dbpassword.age;
      owner = "forgejo";
      group = "forgejo";
    };

    og-oidc-secret = {
      rekeyFile = ./og-oidc-secret.age;
      owner = "serenity";
      group = "users";
    };
  };
}
