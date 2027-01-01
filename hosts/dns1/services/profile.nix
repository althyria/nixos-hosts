{pkgs, ...}: {
  # Shows what the Pi is busy with, as all our traffic goes through it. Start it with
  # `just maintain dns1 profile`, and read it with `just observe dns1 logs profile`.
  systemd.services.profile = {
    description = "Record for 5 seconds what the processor does";
    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "profile";
      WorkingDirectory = "/run/profile";
      Nice = 10; # Our traffic goes first
    };
    path = [pkgs.coreutils pkgs.gnugrep pkgs.perf];
    script = let
      report = options: ''
        perf report --stdio --sort symbol --call-graph none ${options} 2>/dev/null \
          | grep --invert-match --extended-regexp '^(#|$)' | head --lines=40 || true
      '';
    in ''
      perf record --quiet --all-cpus --call-graph fp --freq 499 sleep 5
      echo "Time in each function itself:"
      ${report "--no-children"}
      echo "Time including what it calls:"
      ${report "--children"}
    '';
  };
}
