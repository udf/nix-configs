{
  pkgs,
  customUtils,
  ...
}:
{
  programs.mpv = {
    scriptOpts = {
      autoshotdir = {
        base-dirs = "/booty/media/watching/.*?/:/booty/media/.*?/";
      };
    };

    scripts = [
      (customUtils.mkNamedScript {
        inherit pkgs;
        baseDir = "share/mpv/scripts";
        path = ./autoshotdir.js;
      })
    ];
  };
}
