# Overlays, used by every host.
{
  # Our own packages, as pkgs.<name>.
  additions = final: _prev: import ../pkgs final;

  # Changes to packages from nixpkgs, under their usual name.
  modifications = _final: _prev: {
    # example = prev.example.overrideAttrs (old: {...});
  };
}
