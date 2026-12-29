{
  inputs,
  hostDir,
  hostname,
  ...
}: {
  imports = [
    inputs.agenix.nixosModules.default
    inputs.agenix-rekey.nixosModules.default
  ];

  # Secrets are encrypted for our YubiKey, and rekeyed for each host's SSH key.
  age.rekey = {
    # A path, not a string, so the key is read and the host dir isn't hashed.
    hostPubkey = hostDir + "/ssh_host_ed25519_key.pub";
    masterIdentities = [
      "${inputs.self}/keys/agenix-rekey.pub"
    ];
    storageMode = "local";
    localStorageDir = ../../../secrets/rekeyed + "/${hostname}";
  };

  # Hosts decrypt their secrets with their own SSH keys.
  age.identityPaths = [
    "/etc/ssh/ssh_host_rsa_key"
    "/etc/ssh/ssh_host_ed25519_key"
  ];
}
