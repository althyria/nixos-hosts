# A Pokémon for each host on Grafana's map. They belong to Nintendo, so our public repository only
# says where to find them.
{
  lib,
  pkgs,
}: let
  source = lib.concatStringsSep "/" [
    "https://raw.githubusercontent.com/PokeAPI/sprites"
    "98a4cf94388cbe17071e060640be8a217a1c7a93"
    "sprites/pokemon/versions/generation-v/black-white/animated"
  ];

  # `width` and `height` are the image's own, to stand it in the middle of its square.
  sprite = id: width: height: hash: {
    inherit width height;
    file = pkgs.fetchurl {
      url = "${source}/${toString id}.gif";
      inherit hash;
    };
  };

  sprites = {
    # Lapras, who carries everyone else
    kanto = sprite 131 68 72 "sha256-ev7d+HpXjiZVWld0P9yV/sDnDK4VyuRqXHXvfZ74vt4=";
    # Pikachu, as the network is its element
    dns1 = sprite 25 50 46 "sha256-DdyUxvjNQy4/2JcrTsoqe3L7+vEwwZcHJgif62/brMA=";
    # Growlithe, a guard dog
    vermilion = sprite 58 56 49 "sha256-E0ejtiU84iTodRF2JHbSY4u/Fiv8RbOHeViThBJZm0c=";
    # Jigglypuff, who sings
    celadon = sprite 39 47 46 "sha256-GUenXfIZZojKsoTHEu9MuUBWXtZG9cEQGETN5hDeVhQ=";
    # Porygon, made of code
    saffron = sprite 137 57 53 "sha256-0Ki4qawq8cniH3zLIgI7DLuRdRnq62RFZGFC3/vjNis=";
    # Cubone, who lives there
    lavender = sprite 104 49 43 "sha256-EcddrWS08usyfdAzVZKBQezxLM/Hxq9Z3TYIesApFVI=";
    # Charmander, for the fire of the forge
    cinnabar = sprite 4 41 42 "sha256-1diYgH+2HF6t7s9xoCO1Q8x3QOcsgzvsVJHvvh7ssMI=";
    # Kangaskhan, from the Safari Zone
    fuchsia = sprite 115 78 61 "sha256-GaFEkwpVGfPHeZvijRQOwowLlNG+JsEB2DAXDcJkTVc=";
    # Swablu, with clouds for wings
    route1 = sprite 333 73 49 "sha256-fEir214PQtOvPO6L2IdALHrb5J8S4xS6/NaZLZPdcVc=";
    # Smeargle, who makes pictures
    route2 = sprite 235 58 49 "sha256-p3Z6U7Ap1DuNNDTJR/4jt9UAiCvWTWP4js5pTnqX+PQ=";
    # Squirtle, safe in its shell
    route3 = sprite 7 39 43 "sha256-z7LAeZwGLAm69JyozZRsSlO7QhR+1syBG4h5KBx5qjA=";
    # Snorlax, who keeps everything it eats
    route4 = sprite 143 74 75 "sha256-5oM0B0XbF7FaXF0YRNCTDoEDhE3fGUvMUXp1ttTyOZE=";
    # Slowpoke, as slow as our tarpit
    route5 = sprite 79 65 54 "sha256-llItBtM/IpFOLSzeGgLo70hgN36SQd+kqicHJPN4tRg=";
    # Farfetch'd, who brings its own leek
    route6 = sprite 83 45 49 "sha256-AteJD/dQTzZ/FErLaYk/TqIl+ELetwB28lL7VMJAfr4=";
    # Delibird, who delivers the mail
    route7 = sprite 225 49 52 "sha256-Xvs/D8bIw7jKK4ei89Caga1kpvrzgGr+dJlPpugrDcU=";
  };

  square = 76;
  place = name: {
    width,
    height,
    file,
  }: ''
    gifsicle --unoptimize ${file} \
      | gifsicle --position ${toString ((square - width) / 2)},${toString (square - height)} \
          --logical-screen ${toString square}x${toString square} \
      | gifsicle --scale 2 --optimize > $out/${name}.gif
  '';
in
  pkgs.runCommand "sprites" {nativeBuildInputs = [pkgs.gifsicle];} ''
    mkdir $out
    ${lib.concatStrings (lib.mapAttrsToList place sprites)}
  ''
