{
  pkgs,
  customUtils,
  ...
}:
{
  programs.mpv = {
    bindings = {
      # "Alt+f" = "script-binding autofit-snap";
    };

    scripts = [
      (customUtils.mkNamedScript {
        inherit pkgs;
        baseDir = "share/mpv/scripts";
        path = ./autofit-snap.js;
      })
    ];
  };
}
