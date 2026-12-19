{...}: {
  age.secrets = {
    immich-oauth-secret = {
      rekeyFile = ./immich-oauth-secret.age;
      owner = "immich";
      group = "immich";
    };

    borg-ssh-key.rekeyFile = ./borg-ssh-key.age;

    borgmatic-passphrase = {
      rekeyFile = ./borgmatic-passphrase.age;
      path = "/etc/borgmatic/passphrase.txt";
    };
  };
}
