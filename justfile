# The tools come from our dev shell. direnv opens it here, or run `nix develop` first.

default:
    @just --list

build *ARGS:
  nixos-rebuild build --flake .#{{ARGS}}

# Forward our SSH agent so a YubiKey touch can approve sudo on the host.
# The host copies what it can from our cache, so not everything goes through this machine.
deploy *ARGS:
  NIX_SSHOPTS="-A" nixos-rebuild switch --flake .#{{ARGS}} --target-host {{ARGS}} --sudo --use-substitutes

# Use the password instead, for hosts that don't have YubiKey sudo yet.
deploy-password *ARGS:
  nixos-rebuild switch --flake .#{{ARGS}} --target-host {{ARGS}} -S

boot *ARGS:
  NIX_SSHOPTS="-A" nixos-rebuild boot --flake .#{{ARGS}} --target-host {{ARGS}} --sudo

# Look at a host without a touch: version, problems, network, status or logs <unit>, metrics <query>.
observe HOST *COMMAND: (_ssh "observer" HOST COMMAND)

# Fix small things without a touch: restart <failed unit>, deploy or profile.
maintain HOST *COMMAND: (_ssh "maintenance" HOST COMMAND)

_ssh ACCOUNT HOST *COMMAND:
  #!/usr/bin/env bash
  set -euo pipefail

  # Our repo knows every host's key, so this also works on a new PC.
  known_hosts=$(mktemp)
  trap 'rm -f "$known_hosts"' EXIT
  key=$(find hosts -path '*/{{HOST}}/ssh_host_ed25519_key.pub' -exec cat {} +)
  echo "{{HOST}}.home.arpa $key" > "$known_hosts"

  ssh -n -F none -i ~/.ssh/{{ACCOUNT}} -o IdentityAgent=none -o BatchMode=yes -o ConnectTimeout=5 \
    -o UserKnownHostsFile="$known_hosts" {{ACCOUNT}}@{{HOST}}.home.arpa {{quote(COMMAND)}}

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
  #!/usr/bin/env bash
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
  agenix generate --add-to-git
  git add keys
  agenix rekey --add-to-git

# Take over the weekly update, once you've read its pull request. Then push it.
accept-update:
  git fetch origin update
  git diff --quiet HEAD -- flake.lock
  # Ours must not have changed since, or we'd undo that.
  git diff --quiet FETCH_HEAD^ HEAD -- flake.lock
  git restore --source FETCH_HEAD --staged --worktree flake.lock
  git commit --message "update our inputs" -- flake.lock

# Run a playbook, such as `just ansible 03-proxmox --check --diff`. Needs the YubiKey for kanto.
[working-directory: "ansible"]
ansible PLAYBOOK *ARGS:
  ansible-playbook {{PLAYBOOK}}.yaml --extra-vars "{\"lab\": $(nix eval --json --file ../lab.nix)}" \
    {{ARGS}}

# Give OpenTofu a new token, which replaces the old one. Needs the YubiKey once, for kanto.
tofu-token:
  #!/usr/bin/env bash
  set -euo pipefail

  tmp=$(mktemp --tmpdir="$XDG_RUNTIME_DIR")
  trap 'rm -f "$tmp"' EXIT

  # The state only opens with its own passphrase, so that one goes too.
  rm -f tofu/terraform.tfstate*
  echo "passphrase=$(openssl rand -hex 32)" > "$tmp"
  ssh kanto-root '
    pveum user token remove tofu@pve lab 2>/dev/null || true
    pveum user token add tofu@pve lab --privsep 0 --output-format json
  ' | jq --raw-output \
    'select(."full-tokenid") | "token=\(."full-tokenid")=\(.value)"' >> "$tmp"
  grep --quiet '^token=tofu@pve!lab=.' "$tmp"

  rm -f tofu/secrets.age
  agenix edit --input "$tmp" tofu/secrets.age
  git add --intent-to-add tofu/secrets.age
  echo "now run: just tofu plan -var import=true -out next"

# First `just tofu plan -out next`, and once you've read it, `just tofu apply next`.
# Create or change our guests on Proxmox. Needs the YubiKey, in a normal terminal tab.
tofu *ARGS:
  #!/usr/bin/env bash
  set -euo pipefail

  # Its token for Proxmox, and the passphrase of its state.
  secrets=$(agenix view tofu/secrets.age)
  PROXMOX_VE_API_TOKEN=$(sed -n 's/^token=//p' <<< "$secrets")
  TF_VAR_state_passphrase=$(sed -n 's/^passphrase=//p' <<< "$secrets")
  [[ $PROXMOX_VE_API_TOKEN && $TF_VAR_state_passphrase ]]
  TF_VAR_hosts=$(nix eval --json --file lab.nix hosts)
  SSL_CERT_FILE=$PWD/keys/kanto-ca.pem # Proxmox signs its own certificate
  export PROXMOX_VE_API_TOKEN TF_VAR_state_passphrase TF_VAR_hosts SSL_CERT_FILE

  tofu -chdir=tofu init -upgrade >/dev/null # Nix picks the version of its plugin
  tofu -chdir=tofu {{ARGS}}

update:
  nix flake update

update-input INPUT:
  nix flake update {{INPUT}}
