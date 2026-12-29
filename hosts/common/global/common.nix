{
  pkgs,
  inputs,
  lab,
  ...
}: {
  # Configuration for Nix.
  nix.settings = {
    trusted-users = ["serenity"];
    # Enable Nix Flakes
    experimental-features = ["nix-command" "flakes"];
  };

  # Define a user account.
  users.users.serenity = {
    isNormalUser = true;
    extraGroups = ["wheel"];
    openssh.authorizedKeys.keyFiles = [
      "${inputs.self}/keys/serenity.pub"
    ];
    hashedPassword = "$6$c.ELrHn/TDpLtPGn$ULKyQ/pl6Ec4aQd83AFgi2ZPRUVx.b6RunW8ifl7MPX.J1Nernc4aL4VX5HMCt/qwsG5rl1oiUh34wxb5P2pp.";
  };

  # List packages installed in system profile.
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

  # Enable the OpenSSH daemon.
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

  # Set pi-hole as DNS server.
  networking.search = [ "home.arpa" ];
  networking.nameservers = [lab.gateway];

  # Set our time zone.
  time.timeZone = "Australia/Perth";
}
