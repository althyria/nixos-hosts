{
  lib,
  inputs,
  hostname,
  ...
}: {
  # This host deploys itself from GitHub, so it also works when our Forgejo is down.
  services.pull-deploy = {
    enable = true;
    repository = "althyria/nixos-hosts";
    configuration = hostname;

    # The key we sign commits with. Signing one approves it for every host that imports this.
    signingKeys = [(lib.fileContents "${inputs.self}/keys/signing.pub")];

    # A cleanup during a deploy could delete the system we just built.
    waitFor = ["nix-gc.service"];
  };

  # Building here collects old versions quickly. The running one always stays.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
}
