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

  outputs = { self, nixpkgs, disko, agenix, agenix-rekey, flake-utils, ... } @ inputs: {
    # Expose the necessary information in our flake so agenix-rekey
    # knows where it has too look for secrets and paths.
    agenix-rekey = agenix-rekey.configure {
      userFlake = self;
      # dns1-bootstrap is secretless and has no age options.
      nixosConfigurations = builtins.removeAttrs self.nixosConfigurations ["dns1-bootstrap"];
    };

    # Configure our systems for each host
    nixosConfigurations = {
      dns1 = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          ./hosts/dns1/configuration.nix
          agenix.nixosModules.default
          agenix-rekey.nixosModules.default
          # Generic aarch64 image, boots the Pi 4 through U-Boot.
          # Built natively under qemu-user so we hit the binary cache.
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
        ];
        specialArgs = {
          inherit inputs;
          hostDir = ./hosts/dns1;
          hostname = "dns1";
        };
      };

      # Flash this one first, see hosts/dns1/bootstrap.nix.
      dns1-bootstrap = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          ./hosts/dns1/bootstrap.nix
          "${nixpkgs}/nixos/modules/installer/sd-card/sd-image-aarch64.nix"
        ];
        specialArgs = {
          inherit inputs;
        };
      };

      celadon = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/kanto/towns/celadon/disko.nix
          ./hosts/kanto/towns/celadon/configuration.nix
          disko.nixosModules.disko
          agenix.nixosModules.default
          agenix-rekey.nixosModules.default
        ];
        specialArgs = { 
          inherit inputs;
          hostDir = ./hosts/kanto/towns/celadon;
          hostname = "celadon";
        };
      };

      vermilion = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/kanto/towns/vermilion/configuration.nix
          agenix.nixosModules.default
          agenix-rekey.nixosModules.default
        ];
        specialArgs = { 
          inherit inputs;
          hostDir = ./hosts/kanto/towns/vermilion;
          hostname = "vermilion";
        };
      };

      saffron = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/kanto/towns/saffron/configuration.nix
          agenix.nixosModules.default
          agenix-rekey.nixosModules.default
        ];
        specialArgs = {
          inherit inputs;
          hostDir = ./hosts/kanto/towns/saffron;
          hostname = "saffron";
        };
      };

      route1 = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/kanto/routes/route1/configuration.nix
          agenix.nixosModules.default
          agenix-rekey.nixosModules.default
        ];
        specialArgs = {
          inherit inputs;
          hostDir = ./hosts/kanto/routes/route1;
          hostname = "route1";
        };
      };

      route2 = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/kanto/routes/route2/configuration.nix
          agenix.nixosModules.default
          agenix-rekey.nixosModules.default
        ];
        specialArgs = {
          inherit inputs;
          hostDir = ./hosts/kanto/routes/route2;
          hostname = "route2";
        };
      };

      route3 = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/kanto/routes/route3/configuration.nix
          agenix.nixosModules.default
          agenix-rekey.nixosModules.default
        ];
        specialArgs = {
          inherit inputs;
          hostDir = ./hosts/kanto/routes/route3;
          hostname = "route3";
        };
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
