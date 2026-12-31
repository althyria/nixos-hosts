# Minecraft's server with Forge. nix-minecraft doesn't have it.
{
  cacert,
  fetchurl,
  jdk17_headless,
  lib,
  makeWrapper,
  stdenvNoCC,
  udev,
}: let
  version = "1.20.1-47.1.47";

  # The installer downloads what it needs, so its result is pinned by a hash.
  libraries = stdenvNoCC.mkDerivation {
    pname = "forge-server-libraries";
    inherit version;

    src = fetchurl {
      url = "https://maven.minecraftforge.net/net/minecraftforge/forge/${version}/forge-${version}-installer.jar";
      hash = "sha256-z89QvkygFkX2EibgTZZCPFASuslbrvRWRo5JTft0igc=";
    };

    nativeBuildInputs = [cacert jdk17_headless];
    dontUnpack = true;
    dontFixup = true;

    buildPhase = "java -jar $src --installServer server";
    installPhase = "mv server/libraries $out";

    outputHashMode = "recursive";
    outputHash = "sha256-M5S+SXJY1uONDw1c77sHYcUoB7og63R/9rbXOiCG9Cc=";
  };
in
  stdenvNoCC.mkDerivation {
    pname = "forge-server";
    inherit version;

    nativeBuildInputs = [makeWrapper];
    dontUnpack = true;

    # Its arguments expect the libraries in the folder of the world.
    installPhase = ''
      mkdir -p $out/bin
      sed 's|libraries/|${libraries}/|g; s|=libraries|=${libraries}|' \
        ${libraries}/net/minecraftforge/forge/${version}/unix_args.txt > $out/args.txt

      makeWrapper ${jdk17_headless}/bin/java $out/bin/minecraft-server \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [udev]} \
        --append-flags "@$out/args.txt nogui"
    '';

    meta = {
      description = "Minecraft server with Forge";
      homepage = "https://minecraftforge.net";
      license = lib.licenses.unfreeRedistributable;
      mainProgram = "minecraft-server";
      platforms = ["x86_64-linux"];
    };
  }
