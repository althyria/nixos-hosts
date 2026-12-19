{...}: {
  age.secrets = {
    forgejo-dbpassword = {
      rekeyFile = ./forgejo-dbpassword.age;
      owner = "forgejo";
      group = "forgejo";
    };

    opengist-oauth-secret = {
      rekeyFile = ./opengist-oauth-secret.age;
      owner = "serenity";
      group = "users";
    };

    borg-ssh-key.rekeyFile = ./borg-ssh-key.age;

    borgmatic-passphrase = {
      rekeyFile = ./borgmatic-passphrase.age;
      path = "/etc/borgmatic/passphrase.txt";
    };
  };
}
