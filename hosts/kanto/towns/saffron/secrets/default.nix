{...}: {
  age.secrets = {
    forgejo-dbpassword = {
      rekeyFile = ./forgejo-dbpassword.age;
      owner = "forgejo";
      group = "forgejo";
    };
  };
}
