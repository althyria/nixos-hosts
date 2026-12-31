default:
    @just --list

build *ARGS:
  nix run nixpkgs#nixos-rebuild -- build --flake .#{{ARGS}}

# Forward our SSH agent so a YubiKey touch can approve sudo on the host.
# The host copies what it can from our cache, so not everything goes through this machine.
deploy *ARGS:
  NIX_SSHOPTS="-A" nix run nixpkgs#nixos-rebuild -- switch --flake .#{{ARGS}} --target-host {{ARGS}} --sudo --use-substitutes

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

# Compare the pinned container images of a host with their newest release.
outdated HOST="celadon":
  #!/usr/bin/env -S nix shell --inputs-from . nixpkgs#jq nixpkgs#skopeo --command bash
  set -euo pipefail

  images=$(nix eval --json --quiet --option warn-dirty false \
    .#nixosConfigurations.{{HOST}}.config.virtualisation.oci-containers.containers \
    --apply 'builtins.mapAttrs (_: container: container.image)')

  newest() {
    skopeo inspect --override-os linux --override-arch amd64 --no-tags "docker://$1" \
      | jq -r '.Labels["org.opencontainers.image.version"] // empty'
  }

  while read -r name image; do
    ours=${image##*:}

    # hotio calls its stable channel release, everyone else latest.
    case "$ours" in
      release-*) channel=release ours=${ours#release-} ;;
      *) channel=latest ;;
    esac

    version=$(newest "${image%:*}:$channel") || version=""
    case "$version" in
      "") state="can't find the newest version" ;;
      "$ours") state="up to date" ;;
      *) state="$version is out" ;;
    esac
    printf '%-12s %-14s %s\n' "$name" "$ours" "$state"
  done < <(jq -r 'to_entries[] | "\(.key) \(.value)"' <<< "$images")

# Never add --force-generate, it replaces the secrets we already use.
# Generate the secrets we don't have yet, then rekey. Needs the YubiKey, in a normal terminal tab.
secrets:
  nix develop --command agenix generate --add-to-git
  git add keys
  nix develop --command agenix rekey --add-to-git

# Take over the weekly update, once you've read its pull request. Then push it.
accept-update:
  git fetch origin update
  git diff --quiet HEAD -- flake.lock
  # Ours must not have changed since, or we'd undo that.
  git diff --quiet FETCH_HEAD^ HEAD -- flake.lock
  git restore --source FETCH_HEAD --staged --worktree flake.lock
  git commit --message "update our inputs" -- flake.lock

update:
  nix flake update

update-input INPUT:
  nix flake update {{INPUT}}
