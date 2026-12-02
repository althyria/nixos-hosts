{...}: {
  age.secrets = {
    borgmatic-passphrase = {
      rekeyFile = ./borgmatic-passphrase.age;
      path = "/etc/borgmatic/passphrase.txt";
    };

    rclone-conf = {
      rekeyFile = ./rclone-conf.age;
      path = "/etc/rclone.conf";
    };
  };
}
