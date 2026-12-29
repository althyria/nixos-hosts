{lab, ...}: let
  music = "/srv/multimedia/library/music";
  inherit (lab.subnets) house;
in {
  # Scans the library and shares its database with satellites, which play the files themselves.
  services.mpd = {
    enable = true;
    openFirewall = false; # Opened for the house LAN only, below
    settings = {
      music_directory = music;
      bind_to_address = "any";
      auto_update = true;
      # Without an output MPD looks for a sound card, and we have none.
      audio_output = [
        {
          type = "null";
          name = "This server does not need to play music.";
        }
      ];
    };
  };

  # Satellites read the files over NFSv3, as MPD ignores `version=4` for playback.
  # MPD connects from an unprivileged port, which needs `insecure`.
  services.nfs.server = {
    enable = true;
    mountdPort = 4002; # Random by default, which we couldn't open below
    exports = ''
      ${music} ${house}(ro,insecure,no_subtree_check)
    '';
  };

  # MPD has no password, so only let the house LAN reach it and NFS.
  # NFSv3 needs the portmapper (111) and mountd (4002) next to nfsd (2049).
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${house} -m multiport --dports 111,2049,4002,6600 \
      -j nixos-fw-accept
  '';
}
