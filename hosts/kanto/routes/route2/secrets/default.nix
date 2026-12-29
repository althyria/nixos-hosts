{...}: {
  age.secrets = {
    immich-oauth-secret = {
      rekeyFile = ./immich-oauth-secret.age;
      owner = "immich";
      group = "immich";
    };
  };
}
