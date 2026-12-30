{
  config,
  lab,
  lib,
  pkgs,
  ...
}: let
  # A job runs whatever is in our repository, so it can't reach our other hosts or the house. It
  # needs Traefik to get to Forgejo, and dns1 for names.
  onlyInternet = {
    IPAddressDeny = lib.attrValues lab.subnets;
    IPAddressAllow = [lab.gateway lab.hosts.vermilion];
  };
in {
  services.forgejo-runner.instances.ci = {
    enable = true;

    settings = {
      # Jobs run on the host itself, as a user without any rights.
      runner = {
        labels = ["nixos:host"];
        capacity = 1;
        timeout = "3h";
      };

      server.connections.forgejo = {
        url = "https://git.0x3b.sh/";
        # From Forgejo, next to the token. It isn't secret.
        uuid = "60a6be92-c034-4a9b-b0f9-e5b23d887061";
      };
    };

    secrets.server.connections.forgejo.token_url = config.age.secrets.runner-token.path;

    hostPackages = [pkgs.bash pkgs.coreutils config.nix.package];
  };

  systemd.services = {
    forgejo-runner-ci.serviceConfig = onlyInternet;
    # The daemon does the building and downloading for a job.
    nix-daemon.serviceConfig = onlyInternet;
  };

  # The public address would lead through the house router and back.
  networking.hosts.${lab.hosts.vermilion} = ["git.0x3b.sh"];
}
