# A map of kanto, where each town and route is the host with that name. Places are the middle of a
# host in percent of the map, and have to match the roads in map.svg.
{
  colors,
  lib,
}: let
  places = {
    route2 = [16 20];
    route3 = [30 20];
    route4 = [46 14];
    route5 = [56 28];
    route6 = [66 57];
    route7 = [48 57];
    route1 = [16 45];
    celadon = [40 46];
    saffron = [56 46];
    lavender = [76 46];
    vermilion = [56 68];
    dns1 = [16 70];
    cinnabar = [36 82];
    fuchsia = [76 68];
  };
  hosts = lib.attrNames places;

  # A full address, as Grafana only takes a shorter one for its own images.
  files = "https://grafana.althyria.dev/public/lab";

  # `x` and `y` are its middle, and everything grows with the panel.
  element = name: x: y: width: height: settings:
    {
      inherit name;
      type = "rectangle";
      constraint = {
        horizontal = "scale";
        vertical = "scale";
      };
      placement = {
        left = x - width / 2;
        right = 100 - x - width / 2;
        top = y - height / 2;
        bottom = 100 - y - height / 2;
      };
      background.color.fixed = "transparent";
      border.color.fixed = "transparent";
    }
    // settings;

  text = size: color: value: {
    inherit size;
    align = "center";
    valign = "middle";
    inherit color;
    text = value;
  };
  fixed = value: {
    mode = "fixed";
    fixed = value;
  };

  host = name: let
    links = [
      {
        title = name;
        url = "/d/host?var-host=${name}";
        oneClick = true;
      }
    ];
    x = lib.elemAt places.${name} 0;
    y = lib.elemAt places.${name} 1;
  in [
    (element name x (y - 4) 9 20 {
      inherit links;
      background = {
        color.fixed = "transparent";
        image = fixed "${files}/${name}.gif";
      };
    })
    # Its name turns red when it's down.
    (element "${name} name" x (y + 8.5) 7.5 4.6 {
      inherit links;
      background.color.fixed = colors.bg1; # Keeps the road from running through it
      config = text 14 {field = "up ${name}";} (fixed name);
    })
  ];
in {
  name = "kanto";
  type = "frame";
  background = {
    color.fixed = "transparent";
    image = fixed "${files}/map.svg";
    size = "fill";
  };
  elements = lib.concatMap host hosts;
}
