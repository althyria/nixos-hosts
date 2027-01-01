# What git checks before every commit, and GitHub after every push. Our dev shell installs it.
{pkgs}: let
  inherit (pkgs) lib;
in {
  alejandra.enable = true;
  actionlint.enable = true;

  # Finds what we no longer use.
  deadnix = {
    enable = true;
    excludes = ["hardware-configuration\\.nix$"]; # NixOS made these
  };

  # Only those for Proxmox, as Nix already checks the others when it builds them.
  shellcheck = {
    enable = true;
    files = "^ansible/roles/[a-z_]+/files/(config-backup|observe|thin-pools)$";
    types = lib.mkForce ["text"]; # Nothing else tells that they're scripts
    types_or = lib.mkForce [];
  };

  ansible-lint = {
    enable = true;
    files = "^ansible/";
    pass_filenames = false;
    entry = toString (pkgs.writeShellScript "lint-ansible" ''
      export HOME=''${HOME:-$TMPDIR} PATH=${lib.makeBinPath [pkgs.ansible pkgs.git]}:$PATH
      cd ansible && exec ${lib.getExe pkgs.ansible-lint} --offline -q
    '');
  };

  opentofu = {
    enable = true;
    files = "^tofu/.*\\.tf$";
    entry = "${lib.getExe pkgs.opentofu} fmt -check -diff";
  };

  # Stops a secret before it's in our history, as this repository is public.
  gitleaks = {
    enable = true;
    pass_filenames = false;
    entry = toString (pkgs.writeShellScript "find-secrets" ''
      export PATH=${lib.makeBinPath [pkgs.git]}:$PATH
      exec ${lib.getExe pkgs.gitleaks} git --staged --redact --no-banner
    '');
  };
}
