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

# Look at a host without a touch: version, problems, status <unit> or logs <unit>.
observe HOST *COMMAND:
  @ssh -n -F none -i ~/.ssh/observer -o IdentityAgent=none -o BatchMode=yes \
    -o ConnectTimeout=5 observer@{{HOST}}.home.arpa {{COMMAND}}

# Compare what our hosts run with what this repo builds.
status *HOSTS:
  #!/usr/bin/env bash
  set -euo pipefail

  hosts="{{HOSTS}}"
  if [[ -z $hosts ]]; then
    hosts=$(nix eval --raw --quiet --option warn-dirty false .#nixosConfigurations --apply '
      all: toString (builtins.attrNames (removeAttrs all ["dns1-bootstrap"]))')
  fi

  # The system each host should run, a few at a time as this is slow.
  wanted=$(printf '%s\n' $hosts | xargs -P4 -I% sh -c 'echo "% $(nix eval --raw --quiet \
    --no-eval-cache --option warn-dirty false \
    .#nixosConfigurations.%.config.system.build.toplevel.outPath)"')

  for host in $hosts; do
    system=$(awk -v host="$host" '$1 == host {print $2}' <<< "$wanted")
    if [[ -z $system ]]; then
      printf '%-10s %s\n' "$host" "doesn't evaluate"
      continue
    fi

    paths=$(just observe "$host" version) || paths=""

    case "$paths" in
      "") state="can't log in" ;;
      "$system"*) state="up to date" ;;
      *"$system") state="deployed, but not active" ;;
      *) state="needs a deploy" ;;
    esac
    printf '%-10s %s\n' "$host" "$state"
  done

update:
  nix flake update

update-input INPUT:
  nix flake update {{INPUT}}
