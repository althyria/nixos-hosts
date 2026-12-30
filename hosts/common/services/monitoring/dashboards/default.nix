# Our dashboards as a folder of Grafana's JSON.
{
  lib,
  pkgs,
}: let
  panels = import ./panels.nix {inherit lib;};

  # On a phone its panels stack below each other.
  dashboard = uid: settings:
    {
      inherit uid;
      timezone = "browser";
      refresh = "1m";
      schemaVersion = 39;
      time = {
        from = "now-24h";
        to = "now";
      };
      # Each one links to all the others.
      tags = ["lab"];
      links = [
        {
          type = "dashboards";
          title = "";
          tags = ["lab"];
          asDropdown = false;
        }
      ];
    }
    // settings;

  files = {
    lab = ./kanto.nix;
    host = ./host.nix;
    internet = ./internet.nix;
    tarpit = ./tarpit.nix;
  };
in
  pkgs.linkFarm "dashboards" (
    lib.mapAttrs' (uid: file: {
      name = "${uid}.json";
      value = pkgs.writeText "${uid}.json" (
        builtins.toJSON (dashboard uid (import file {inherit lib panels;}))
      );
    })
    files
  )
