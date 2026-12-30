{...}: {
  # Lets us report to CrowdSec on vermilion, which has it too.
  age.secrets.crowdsec-route5-password = {
    rekeyFile = ./crowdsec-route5-password.age;
    generator.script = "alnum";
  };
}
