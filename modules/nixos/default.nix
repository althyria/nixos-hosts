# Our own NixOS modules, for what nixpkgs has no module for. Every host can use them, but they
# do nothing until enabled. Our settings for them live in hosts/.
{
  deploy-guard = ./deploy-guard.nix;
  opengist = ./opengist.nix;
  pull-deploy = ./pull-deploy.nix;
}
