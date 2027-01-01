{
  lib,
  pkgs,
  ...
}: let
  sites = removeAttrs (import ./traefik/sites.nix) ["home"];

  # What everyone at home uses. A new site shows up under the last title until it's in here.
  watch = ["jellyfin" "navidrome" "seerr"];
  home = ["immich" "mealie" "opencloud" "vaultwarden"];
  code = ["forgejo" "opengist"];
  rest = lib.subtractLists (watch ++ home ++ code) (lib.attrNames sites);

  collection = pkgs.fetchFromGitHub {
    owner = "selfhst";
    repo = "icons";
    rev = "c36718042801090da679aa82777a72e4eb961ab5";
    sparseCheckout = ["svg"];
    hash = "sha256-NhsGl5DAqdpGdMDKuXCU+oABOlMudNyO9PYmTUTGjko=";
  };

  # Only ours, as there are thousands. A site without one just shows its name.
  icons = pkgs.runCommand "homepage-icons" {} ''
    mkdir $out
    for site in ${toString (lib.attrNames sites)}; do
      cp ${collection}/svg/$site.svg $out/ || echo "$site has no icon"
    done
    # Their own icons are too dark for our background.
    for site in radarr vaultwarden; do
      cp --force ${collection}/svg/$site-light.svg $out/$site.svg
    done
  '';

  list = title: names: {
    inherit title;
    type = "monitor";
    cache = "1m";
    sites =
      map (name: {
        title = name;
        url = "https://${sites.${name}.domain}";
        # Asks the service itself, so a page that's open doesn't fill Traefik's logs.
        check-url = sites.${name}.url;
        alt-status-codes = [401]; # qBittorrent wants a login first
        icon = "/assets/${name}.svg";
        same-tab = true;
      })
      names;
  };
in {
  # Links to everything in sites.nix, and shows whether it's up.
  services.glance = {
    enable = true;
    settings = {
      server = {
        port = 8085;
        proxied = true;
        assets-path = icons;
      };

      # Gruvbox Material Dark, in the HSL that Glance wants.
      theme = {
        background-color = "0 0 16";
        primary-color = "37 62 59";
        positive-color = "70 36 55";
        negative-color = "3 76 65";
        contrast-multiplier = 1.3;
        disable-picker = true;
      };
      branding = {
        app-name = "Home";
        hide-footer = true;
      };

      pages = [
        {
          name = "Home";
          width = "slim";
          center-vertically = true;
          hide-desktop-navigation = true;
          columns = [
            {
              size = "full";
              widgets = [
                (list "Watch and listen" watch)
                (list "At home" home)
                (list "Code" code)
                (list "Behind the scenes" rest)
              ];
            }
          ];
        }
      ];
    };
  };
}
