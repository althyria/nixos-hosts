{
  description = "Proxmox NixOS VMS + LXC";

  inputs = {
    # Follow the unstable branch of nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Collection of pure Nix functions
    flake-utils.url = "github:numtide/flake-utils";

    # Disk management
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    # Automatic rekeying of secrets
    agenix.url = "github:ryantm/agenix";
    agenix-rekey.url = "github:oddlama/agenix-rekey";
    agenix-rekey.inputs.nixpkgs.follows = "nixpkgs";

    # CrowdSecurity
    crowdsec.url = "git+https://codeberg.org/kampka/nix-flake-crowdsec.git";
    crowdsec.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, agenix-rekey, flake-utils, ... } @ inputs: let
    lab = import ./lab.nix;
    inherit (import ./lib {inherit inputs lab;}) mkHost;
  in {
    # Expose the necessary information in our flake so agenix-rekey
    # knows where it has too look for secrets and paths.
    agenix-rekey = agenix-rekey.configure {
      userFlake = self;
      # dns1-bootstrap is secretless and has no age options.
      nixosConfigurations = builtins.removeAttrs self.nixosConfigurations ["dns1-bootstrap"];
    };

    # Every host, named after its directory.
    nixosConfigurations =
      nixpkgs.lib.mapAttrs mkHost {
        dns1 = {
          hostDir = ./hosts/dns1;
          system = "aarch64-linux";
        };

        # Kanto
        celadon.hostDir = ./hosts/kanto/towns/celadon;
        saffron.hostDir = ./hosts/kanto/towns/saffron;
        vermilion.hostDir = ./hosts/kanto/towns/vermilion;
        route1.hostDir = ./hosts/kanto/routes/route1;
        route2.hostDir = ./hosts/kanto/routes/route2;
        route3.hostDir = ./hosts/kanto/routes/route3;
      }
      // {
        # Flash this one first, see hosts/dns1/bootstrap.nix.
        dns1-bootstrap = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          modules = [./hosts/dns1/bootstrap.nix];
          specialArgs = {inherit inputs lab;};
        };
      };

    # SD card images, build with: nix build .#images.dns1
    images = {
      dns1 = self.nixosConfigurations.dns1-bootstrap.config.system.build.sdImage;
    };
  }

    # Setup our devShells for nix develop
  // flake-utils.lib.eachDefaultSystem (system: rec {
    pkgs = import nixpkgs {
      inherit system;
      overlays = [ agenix-rekey.overlays.default ];
    };
    devShells.default = pkgs.mkShell {
      packages = [ pkgs.agenix-rekey ];
    };
  });
}
