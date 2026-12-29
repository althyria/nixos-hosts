# Jellyfin with working seeking when the video is copied and only the audio is converted.
{jellyfin}:
jellyfin.overrideAttrs (old: {
  patches =
    (old.patches or [])
    ++ [
      # Segments drift away from the playlist after a skip.
      # Drop once a release includes it: https://github.com/jellyfin/jellyfin/pull/18383
      ./jellyfin-hls-seek.patch
      # Black screen after a skip, as open-GOP keyframes lack the SPS/PPS.
      # Our own fix, not upstream yet.
      ./jellyfin-h264-parameter-sets.patch
    ];
})
