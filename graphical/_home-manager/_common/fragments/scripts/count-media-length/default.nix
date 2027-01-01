{ pkgs, ... }:
{
  custom.devShell.pythonPackageFns = [ (ps: [ ps.ffmpeg-python ]) ];

  namedPackages.count-media-length = pkgs.writers.writePython3Bin "count-media-length" {
    libraries = [ pkgs.python3Packages.ffmpeg-python ];
    flakeIgnore = [
      "E111"
      "E501"
    ];
  } (builtins.readFile ./count_media_length.py);
}
