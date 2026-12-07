{...}: {
  age.secrets = {
    immich-oauth-secret = {
      rekeyFile = ./immich-oauth-secret.age;
      owner = "immich";
      group = "immich";
    };

    borgmatic-passphrase = {
      rekeyFile = ./borgmatic-passphrase.age;
      path = "/etc/borgmatic/passphrase.txt";
    };
  };
}
