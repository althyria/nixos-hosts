default:
    @just --list

build *ARGS:
  nix run nixpkgs#nixos-rebuild -- build --flake .#{{ARGS}}

# Forward our SSH agent so a YubiKey touch can approve sudo on the host.
deploy *ARGS:
  NIX_SSHOPTS="-A" nix run nixpkgs#nixos-rebuild -- switch --flake .#{{ARGS}} --target-host {{ARGS}} --sudo

# Use the password instead, for hosts that don't have YubiKey sudo yet.
deploy-password *ARGS:
  nix run nixpkgs#nixos-rebuild -- switch --flake .#{{ARGS}} --target-host {{ARGS}} -S

boot *ARGS:
  NIX_SSHOPTS="-A" nix run nixpkgs#nixos-rebuild -- boot --flake .#{{ARGS}} --target-host {{ARGS}} --sudo

update:
  nix flake update

update-input INPUT:
  nix flake update {{INPUT}}
