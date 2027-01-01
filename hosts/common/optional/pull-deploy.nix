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

    # lavender remembers what GitHub said, see ci-cache.nix. Without it we ask GitHub ourselves. It
    # can't approve anything by itself, as we always check the signature too.
    apiUrls = [
      "http://lavender.home.arpa:8060"
      "https://api.github.com/repos/althyria/nixos-hosts"
    ];

    # The key we sign commits with. Signing one approves it for every host that imports this.
    signingKeys = [(lib.fileContents "${inputs.self}/keys/signing.pub")];

    # A cleanup during a deploy could delete the system we just built.
    waitFor = ["nix-gc.service"];
  };
}
