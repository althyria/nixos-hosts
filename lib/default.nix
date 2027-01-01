# Our own functions, imported by flake.nix.
{
  inputs,
  lab,
}: {
  # Builds a host from its directory, adding what every host needs.
  mkHost = hostname: {
    hostDir,
    system ? "x86_64-linux",
  }:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      modules =
        [
          (hostDir + "/configuration.nix")
          ../hosts/common/global/age.nix
          ../hosts/common/global/cache.nix
          ../hosts/common/global/common.nix
          ../hosts/common/global/logs.nix
          ../hosts/common/global/metrics.nix
          ../hosts/common/global/observer.nix
          ../hosts/common/global/maintenance.nix
          ../hosts/common/global/versions.nix
        ]
        ++ builtins.attrValues inputs.self.nixosModules;
      specialArgs = {inherit inputs lab hostDir hostname;};
    };
}
