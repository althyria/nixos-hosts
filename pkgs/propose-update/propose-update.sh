# Updates our inputs, builds every x86 host with them, and opens a pull request that says what
# changes. It reads SERVER, REPOSITORY and TOKEN from the environment.
# shellcheck shell=bash

branch=update
# We change these ourselves, together with the code that needs them.
ours='["crowdsec", "minecraft-modpack"]'

tmp=$(mktemp --directory)
trap 'rm -rf "$tmp"' EXIT

# Both keep the token out of the arguments, which every user on the host can see.
api() {
  curl --silent --show-error --fail-with-body --max-time 60 \
    --header @<(echo "Authorization: token $TOKEN") --header "Content-Type: application/json" \
    "$SERVER/api/v1/repos/$REPOSITORY/$1" "${@:2}"
}
push() {
  GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.extraHeader \
    GIT_CONFIG_VALUE_0="Authorization: token $TOKEN" git push --quiet "$@"
}

# The versions of a host's services, or null if it doesn't evaluate.
versions() {
  nix eval --json "$1#nixosConfigurations.$2.config.system.build.versions" 2>/dev/null || echo null
}

git clone --quiet --depth 1 --branch master "$SERVER/$REPOSITORY.git" "$tmp/old"
cp -r "$tmp/old" "$tmp/new"
cd "$tmp/new"

mapfile -t inputs < <(jq -r --argjson ours "$ours" \
  '.nodes.root.inputs | keys - $ours | .[]' flake.lock)
nix flake update "${inputs[@]}"

if git diff --quiet; then
  echo "everything is up to date"
  exit 0
fi

mapfile -t hosts < <(nix eval --json "$tmp/new#nixosConfigurations" --apply '
  hosts: builtins.filter (name: name != "dns1-bootstrap") (builtins.attrNames hosts)' | jq -r '.[]')
arm=$(nix eval --json "$tmp/new#nixosConfigurations" --apply '
  builtins.mapAttrs (_: host: host.pkgs.stdenv.hostPlatform.isAarch64)')

# The links keep our cache from forgetting the builds before we take over the update.
mkdir -p "$HOME/builds"
echo '[]' >"$tmp/versions"
: >"$tmp/broken"

# One at a time, as evaluating them together needs too much memory.
for host in "${hosts[@]}"; do
  echo "::group::$host"
  system="$tmp/new#nixosConfigurations.$host.config.system.build.toplevel"

  # We can't build for ARM, so GitHub does that.
  if [[ $(jq --arg host "$host" '.[$host]' <<<"$arm") == true ]]; then
    command=(nix eval --raw "$system.drvPath")
  else
    command=(nix build --print-build-logs --out-link "$HOME/builds/update-$host" "$system")
  fi

  if ! "${command[@]}" 2>&1 | tee "$tmp/log"; then
    {
      echo "### $host is broken"
      echo '```'
      grep -v '^warning:' "$tmp/log" | tail -n 15 | cut -c1-300
      echo '```'
    } >>"$tmp/broken"
  fi

  jq --arg host "$host" --argjson old "$(versions "$tmp/old" "$host")" \
    --argjson new "$(versions "$tmp/new" "$host")" \
    '. + [{host: $host, old: ($old // {}), new: ($new // {})}]' \
    "$tmp/versions" >"$tmp/versions.new"
  mv "$tmp/versions.new" "$tmp/versions"
  echo "::endgroup::"
done

# One line for each service that changes, with the hosts it runs on.
changes=$(jq -r '
  [.[] | .host as $host | .old as $old | .new | to_entries[]
    | select($old[.key] != null and $old[.key] != .value)
    | {name: .key, old: $old[.key], new: .value, host: $host}]
  | group_by([.name, .old, .new])[]
  | "| \(.[0].name) | \(.[0].old) | \(.[0].new) | \(map(.host) | join(", ")) |"' "$tmp/versions")

{
  if [[ -s $tmp/broken ]]; then
    cat "$tmp/broken"
  else
    echo "Every x86 host builds. GitHub builds dns1."
  fi
  echo
  if [[ -n $changes ]]; then
    printf '| Service | Now | New | Hosts |\n|---|---|---|---|\n%s\n' "$changes"
  elif [[ ! -s $tmp/broken ]]; then
    echo "None of our services get a new version, only what's below them."
  fi
  echo
  echo "Read the release notes, then run \`just accept-update\`. Don't merge it here."
} >"$tmp/body"
cat "$tmp/body"

git switch --quiet --create "$branch"
git -c user.name=cinnabar -c user.email=cinnabar@home.arpa -c commit.gpgSign=false \
  commit --quiet --message "update our inputs" -- flake.lock
push --force origin "$branch"

title="weekly update"
if [[ -s $tmp/broken ]]; then title+=", broken"; fi
request=$(jq --null-input --arg title "$title" --rawfile body "$tmp/body" --arg head "$branch" \
  '{title: $title, body: $body, head: $head, base: "master"}')

number=$(api "pulls?state=open&limit=50" | jq --arg head "$branch" \
  'map(select(.head.ref == $head))[0].number // empty')
if [[ -n $number ]]; then
  api "pulls/$number" --request PATCH --data "$(jq 'del(.head, .base)' <<<"$request")" >/dev/null
else
  api pulls --data "$request" >/dev/null
fi
