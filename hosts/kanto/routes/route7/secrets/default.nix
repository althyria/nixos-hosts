{...}: {
  age.secrets = {
    # Written as [smtp.startmail.com]:465 <address>:<app password>.
    mail-login = {
      rekeyFile = ./mail-login.age;
      owner = "postfix";
    };
  };
}
