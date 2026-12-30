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
      # A new key makes the existing database unreadable.
      generator.script = "alnum";
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    authelia-jwt_secret = {
      rekeyFile = ./authelia-jwt_secret.age;
      generator.script = "alnum";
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
      generator.script = "alnum";
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    authelia-oidc_hmac = {
      rekeyFile = ./authelia-oidc_hmac.age;
      generator.script = "alnum";
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    authelia-oidc_key = {
      rekeyFile = ./authelia-oidc_key.age;
      generator.script = {pkgs, ...}: "${pkgs.openssl}/bin/openssl genrsa 4096";
      owner = "authelia";
      group = "authelia";
      mode = "0400";
    };

    crowdsec-bouncer-key = {
      rekeyFile = ./crowdsec-bouncer-key.age;
      generator.script = "alnum";
      owner = "traefik";
      group = "crowdsec";
      mode = "0440";
    };

    crowdsec-route5-password.rekeyFile =
      ../../../routes/route5/secrets/crowdsec-route5-password.age;

    crowdsec-enroll-key = {
      rekeyFile = ./crowdsec-enroll-key.age;
      owner = "crowdsec";
      group = "crowdsec";
      mode = "0400";
    };
  };
}
