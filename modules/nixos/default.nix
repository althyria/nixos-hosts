# Our own NixOS modules, for services nixpkgs has no module for. Every host can use them, but
# they do nothing until enabled. Our settings for them live in hosts/.
{
  opengist = ./opengist.nix;
}
