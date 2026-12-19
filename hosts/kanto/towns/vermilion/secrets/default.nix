{...}: {
  age.secrets = {
    traefik-env = {
      rekeyFile = ./traefik-env.age;
      owner = "traefik";
      group = "traefik";
      mode = "0400";
    };

    authelia-storage-key = {
      rekeyFile = ./authelia-storage-key.age;
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    authelia-jwt_secret = {
      rekeyFile = ./authelia-jwt_secret.age;
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    authelia-users_database = {
      rekeyFile = ./authelia-users_database.age;
      path = "/var/lib/authelia-main/users_database.yml";
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    authelia-session_secret = {
      rekeyFile = ./authelia-session_secret.age;
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    authelia-oidc_hmac = {
      rekeyFile = ./authelia-oidc_hmac.age;
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    authelia-oidc_key = {
      rekeyFile = ./authelia-oidc_key.age;
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    crowdsec-bouncer-key = {
      rekeyFile = ./crowdsec-bouncer-key.age;
      owner = "traefik";
      group = "crowdsec";
      mode = "0440";
    };

    crowdsec-enroll-key = {
      rekeyFile = ./crowdsec-enroll-key.age;
      owner = "crowdsec";
      group = "crowdsec";
      mode = "0400";
    };

    borg-ssh-key.rekeyFile = ./borg-ssh-key.age;

    borgmatic-passphrase = {
      rekeyFile = ./borgmatic-passphrase.age;
      path = "/etc/borgmatic/passphrase.txt";
    };
  };
}
