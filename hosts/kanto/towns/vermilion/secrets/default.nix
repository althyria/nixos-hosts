{...}: {
  age.secrets = {
    traefik-env = {
      rekeyFile = ./traefik-env.age;
      owner = "traefik";
      group = "traefik";
      mode = "0400";
    };

    # authelia-storage-key = {
    #   rekeyFile = ./authelia-storage-key.age;
    #   owner = "authelia";
    #   group = "authelia";
    #   mode = "0400";
    # };

    # authelia-jwt_secret = {
    #   rekeyFile = ./authelia-jwt_secret.age;
    #   owner = "authelia";
    #   group = "authelia";
    #   mode = "0400";
    # };

    # authelia-users_database = {
    #   rekeyFile = ./authelia-users_database.age;
    #   path = "/etc/authelia/users_database.yml";
    #   owner = "authelia";
    #   group = "authelia";
    #   mode = "0400";
    # };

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
  };
}
