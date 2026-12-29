# Our own functions, imported by flake.nix.
{inputs}: {
  # Builds a host from its directory, adding what every host needs.
  mkHost = hostname: {
    hostDir,
    system ? "x86_64-linux",
  }:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [
        (hostDir + "/configuration.nix")
        ../hosts/common/global/age.nix
        ../hosts/common/global/common.nix
      ];
      specialArgs = {inherit inputs hostDir hostname;};
    };
}
