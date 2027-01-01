{
  description = "Proxmox NixOS VMS + LXC";

  inputs = {
    # Rolling release, so we get updates early.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Helpers for building outputs for every system.
    flake-utils.url = "github:numtide/flake-utils";

    # Declarative disk layouts, for our VMs.
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    # Secrets, encrypted for the YubiKey and rekeyed for each host.
    agenix.url = "github:ryantm/agenix";
    agenix-rekey.url = "github:oddlama/agenix-rekey";
    agenix-rekey.inputs.nixpkgs.follows = "nixpkgs";

    # Checks that run before every commit.
    git-hooks.url = "github:cachix/git-hooks.nix";
    git-hooks.inputs.nixpkgs.follows = "nixpkgs";

    # Our fork of the CrowdSec module, used instead of the one in nixpkgs. It lives on Codeberg, but
    # that's down more often than GitHub, which our CI needs anyway.
    crowdsec.url = "github:althyria/nix-flake-crowdsec";
    crowdsec.inputs.nixpkgs.follows = "nixpkgs";

    # Minecraft servers with mods, and our list of mods.
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
    nix-minecraft.inputs.nixpkgs.follows = "nixpkgs";
    minecraft-modpack.url = "github:althyria/minecraft-modpack";
    minecraft-modpack.flake = false;
  };

  outputs = {
    self,
    nixpkgs,
    agenix-rekey,
    flake-utils,
    git-hooks,
    ...
  } @ inputs: let
    lab = import ./lab.nix;
    inherit (import ./lib {inherit inputs lab;}) mkHost;

    hooksFor = pkgs:
      git-hooks.lib.${pkgs.stdenv.hostPlatform.system}.run {
        src = ./.;
        hooks = import ./hooks.nix {inherit pkgs;};
      };
  in
    {
      # Tells agenix-rekey which hosts and secrets we have.
      agenix-rekey = agenix-rekey.configure {
        userFlake = self;
        # dns1-bootstrap has no secrets, so it has no age options either.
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
          cinnabar.hostDir = ./hosts/kanto/towns/cinnabar;
          fuchsia.hostDir = ./hosts/kanto/towns/fuchsia;
          lavender.hostDir = ./hosts/kanto/towns/lavender;
          saffron.hostDir = ./hosts/kanto/towns/saffron;
          vermilion.hostDir = ./hosts/kanto/towns/vermilion;
          route1.hostDir = ./hosts/kanto/routes/route1;
          route2.hostDir = ./hosts/kanto/routes/route2;
          route3.hostDir = ./hosts/kanto/routes/route3;
          route4.hostDir = ./hosts/kanto/routes/route4;
          route5.hostDir = ./hosts/kanto/routes/route5;
          route6.hostDir = ./hosts/kanto/routes/route6;
          route7.hostDir = ./hosts/kanto/routes/route7;
        }
        // {
          # Flash this one first, see hosts/dns1/bootstrap.nix.
          dns1-bootstrap = nixpkgs.lib.nixosSystem {
            system = "aarch64-linux";
            modules = [./hosts/dns1/bootstrap.nix];
            specialArgs = {inherit inputs lab;};
          };
        };

      # Our own modules, which other flakes can use too.
      nixosModules = import ./modules/nixos;

      # SD card images, built with `nix build .#images.dns1`.
      images = {
        dns1 = self.nixosConfigurations.dns1-bootstrap.config.system.build.sdImage;
      };

      # Our own packages, and the overlays that give them to our hosts.
      packages.x86_64-linux = import ./pkgs nixpkgs.legacyPackages.x86_64-linux;
      overlays = import ./overlays;

      # What our hooks check, and tests in a VM. Run one with
      # `nix build .#checks.x86_64-linux.pull-deploy`.
      checks.x86_64-linux = {
        hooks = hooksFor nixpkgs.legacyPackages.x86_64-linux;
        pull-deploy = import ./tests/pull-deploy.nix {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          module = self.nixosModules.pull-deploy;
        };
        deploy-guard = import ./tests/deploy-guard.nix {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          module = self.nixosModules.deploy-guard;
        };
        maintenance = import ./tests/maintenance.nix {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          inherit lab;
        };
        dns1-network = import ./tests/dns1-network.nix {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          inherit lab;
        };
      };
    }
    // flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [agenix-rekey.overlays.default];
      };
    in {
      # Everything our justfile needs, in the versions we pinned.
      devShells.default = pkgs.mkShell {
        inherit (hooksFor pkgs) shellHook;
        packages = [
          pkgs.agenix-rekey
          pkgs.ansible
          pkgs.jq
          pkgs.just
          pkgs.nixos-rebuild-ng
          pkgs.skopeo
          (import ./pkgs pkgs).tofu
        ];
      };

      # Checks our playbooks, see ansible/README.md. Separate, as QEMU is big.
      devShells.ansible = pkgs.mkShell {
        packages = [
          pkgs.ansible
          pkgs.ansible-lint
          pkgs.molecule
          pkgs.procps
          pkgs.qemu_kvm
        ];
      };

      # Formats every Nix file with `nix fmt .`.
      formatter = pkgs.alejandra;
    });
}
