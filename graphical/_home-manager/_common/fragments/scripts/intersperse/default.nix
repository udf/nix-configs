{ pkgs, ... }:
{
  namedPackages.intersperse = pkgs.writers.writePython3Bin "intersperse" {
    libraries = [ ];
    flakeIgnore = [
      "E111"
      "E501"
    ];
  } (builtins.readFile ./intersperse.py);
}
