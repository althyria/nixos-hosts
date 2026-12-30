{
  pkgs,
  inputs,
  lab,
  ...
}: {
  nix = {
    # Everything comes from our flake.
    channel.enable = false;

    settings = {
      trusted-users = ["serenity"];
      experimental-features = ["nix-command" "flakes"];
    };

    # Old versions fill up our small disks. The running one always stays.
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  nixpkgs.overlays = builtins.attrValues inputs.self.overlays;

  users.users.serenity = {
    isNormalUser = true;
    extraGroups = ["wheel"];
    openssh.authorizedKeys.keyFiles = [
      "${inputs.self}/keys/serenity.pub"
    ];
    hashedPassword = "$6$c.ELrHn/TDpLtPGn$ULKyQ/pl6Ec4aQd83AFgi2ZPRUVx.b6RunW8ifl7MPX.J1Nernc4aL4VX5HMCt/qwsG5rl1oiUh34wxb5P2pp.";
  };

  # Tools we want on every host.
  environment.systemPackages = with pkgs; [
    vim
    wget
    tree
    rclone
    just
    htop
    nano
    unzip
    zip
    ranger
    tmux
    git
    lynx
  ];

  # Only allow logins with a key, and never as root.
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PubkeyAuthentication = true;
      PasswordAuthentication = false;
    };
  };

  # Let sudo accept a YubiKey touch through the forwarded SSH agent.
  # The password stays as a fallback when no agent is available.
  security.pam = {
    rssh = {
      enable = true;
      settings.cue = true;
    };
    services.sudo.rssh = true;
  };

  # Pi-hole on dns1 knows our hosts by name.
  networking.search = ["home.arpa"];
  networking.nameservers = [lab.gateway];

  time.timeZone = "Australia/Perth";
}
