{...}: {
  age.secrets = {
    # Forgejo shows it once, when we add the runner there.
    runner-token.rekeyFile = ./runner-token.age;

    cache-key = {
      rekeyFile = ./cache-key.age;
      # Hosts need the public key to trust our cache, so that goes in keys.
      generator.script = {pkgs, ...}: ''
        nix="${pkgs.nix}/bin/nix --extra-experimental-features nix-command"
        key=$($nix key generate-secret --key-name cinnabar.home.arpa-1)
        $nix key convert-secret-to-public <<< "$key" > keys/cache.pub
        echo "$key"
      '';
    };
  };
}
