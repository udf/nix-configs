{
  pkgs,
  ...
}:
{
  namedPackages.link-watching = pkgs.writers.writePython3Bin "link-watching" {
    libraries = [ ];
    flakeIgnore = [
      "E111"
      "E114"
      "E121"
      "E501"
    ];
  } (builtins.readFile ./link_watching.py);
}
