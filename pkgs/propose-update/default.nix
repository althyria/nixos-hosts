{
  curl,
  git,
  jq,
  nix,
  writeShellApplication,
}:
writeShellApplication {
  name = "propose-update";
  runtimeInputs = [curl git jq nix];
  text = builtins.readFile ./propose-update.sh;
}
