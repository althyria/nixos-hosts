# Deploys the newest commit, once it's signed and passed CI. The module sets the variables.
# shellcheck shell=bash

# What we know is kept as git refs: fetched, deployed, and failed.
repo=/var/lib/pull-deploy/repo.git
ci_failed=/var/lib/pull-deploy/ci-failed

commit_of() { git -C "$repo" rev-parse --quiet --verify "refs/pull-deploy/$1" || true; }
remember() { git -C "$repo" update-ref "refs/pull-deploy/$1" "$2"; }
forget() { git -C "$repo" update-ref -d "refs/pull-deploy/$1"; }

stop() {
  echo "$1" >&2
  exit 1
}

is_signed() {
  git -C "$repo" -c gpg.ssh.allowedSignersFile="$allowed_signers" -c gpg.minTrustLevel=fully \
    verify-commit "$1"
}

# Prints success, pending or failed, from the first address that gives a proper answer.
ci_result() {
  local url result
  for url in "${runs_urls[@]}"; do
    result=$(
      curl --silent --show-error --fail --max-time 30 \
        "$url?head_sha=$1&branch=$branch&event=push" |
        jq --raw-output --arg commit "$1" '
          [.workflow_runs[] | select(.head_sha == $commit)]
          | if any(.conclusion == "success") then "success"
            elif length == 0 or any(.status != "completed") then "pending"
            else "failed" end'
    ) || continue
    if [[ -n $result ]]; then
      echo "$result"
      return
    fi
  done
}

activate() {
  nix-env --profile /nix/var/nix/profiles/system --set "$1" &&
    timeout 10m "$1/bin/switch-to-configuration" switch
}

failed_units() { systemctl list-units --state=failed --plain --no-legend | awk '{print $1}' | sort; }

is_healthy() {
  local new_failures url
  new_failures=$(comm -13 <(echo "$failed_before") <(failed_units))
  if [[ -n $new_failures ]]; then
    echo "failed since the deploy: ${new_failures//$'\n'/ }"
    return 1
  fi

  for url in "${health_urls[@]}"; do
    curl --silent --fail --output /dev/null --max-time 10 "$url" || {
      echo "$url doesn't answer"
      return 1
    }
  done

  # Without this we could never fetch the fix.
  timeout 30 git ls-remote --quiet "$git_url" >/dev/null || {
    echo "can't reach $git_url"
    return 1
  }
}

# Good means healthy three times in a row, because a service can crash a while after it starts.
becomes_healthy() {
  local passes=0
  for _ in {1..24}; do
    sleep 5
    if is_healthy; then
      passes=$((passes + 1))
      if ((passes == 3)); then return 0; fi
    else
      passes=0
    fi
  done
  return 1
}

for unit in "${busy_units[@]}"; do
  case $(systemctl show --property=ActiveState --value "$unit") in
    active | activating | reloading | deactivating)
      echo "$unit is running, trying again later"
      exit 0
      ;;
  esac
done

[[ -d $repo ]] || git init --quiet --bare "$repo"
timeout 5m git -C "$repo" fetch --quiet "$git_url" "+refs/heads/$branch:refs/pull-deploy/fetched"

commit=$(commit_of fetched)
deployed=$(commit_of deployed)

if [[ $commit == "$deployed" ]]; then exit 0; fi

# Fails every time, so it stays visible until there's a new commit.
if [[ $commit == "$(commit_of failed)" ]]; then
  stop "$commit failed to deploy before, waiting for a new commit"
fi

if [[ -n $deployed ]] && ! git -C "$repo" merge-base --is-ancestor "$deployed" "$commit"; then
  stop "$commit doesn't build on $deployed, was the history rewritten?"
fi

is_signed "$commit" || stop "$commit isn't signed by a key we trust"

# GitHub answers 60 questions an hour for our whole network, so ask less often once CI failed.
if [[ -n $(find "$ci_failed" -mmin -60 2>/dev/null) && $(<"$ci_failed") == "$commit" ]]; then
  exit 0
fi

case $(ci_result "$commit") in
  success) rm -f "$ci_failed" ;;
  pending)
    echo "waiting for CI on $commit"
    exit 0
    ;;
  failed)
    echo "$commit didn't pass CI, asking again in an hour"
    echo "$commit" >"$ci_failed"
    exit 0
    ;;
  *) stop "can't find out if $commit passed CI" ;;
esac

system=$(timeout 2h nix --extra-experimental-features "nix-command flakes" build \
  --no-link --print-out-paths --no-update-lock-file \
  "git+file://$repo?ref=refs/pull-deploy/fetched&rev=$commit#nixosConfigurations.\"$configuration\".config.system.build.toplevel")
system=$(readlink --canonicalize-existing "$system")
previous=$(readlink --canonicalize-existing /run/current-system)

if [[ $system == "$previous" ]]; then
  echo "$commit changes nothing here"
  remember deployed "$commit"
  exit 0
fi

if in_use; then
  echo "someone uses this host, trying $commit again later"
  exit 0
fi

echo "deploying $commit"
failed_before=$(failed_units)

# Counts as failed until it proves itself, so a crash halfway isn't tried again and again.
remember failed "$commit"

if activate "$system" && becomes_healthy; then
  remember deployed "$commit"
  forget failed
  echo "deployed $commit"
  exit 0
fi

echo "$commit isn't healthy, rolling back to $previous" >&2
activate "$previous" || stop "THE ROLLBACK FAILED TOO, this host needs a person"
stop "rolled back $commit"
