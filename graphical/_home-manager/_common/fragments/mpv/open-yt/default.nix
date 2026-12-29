{
  pkgs,
  customUtils,
  ...
}:
{
  programs.mpv = {
    scripts = [
      (customUtils.mkNamedScript {
        inherit pkgs;
        baseDir = "share/mpv/scripts";
        path = ./open-yt.js;
      })
    ];
  };
}
