{
  pkgs,
  customUtils,
  ...
}:
{
  programs.mpv = {
    scriptOpts = {
      clip = {
        directory = "~/mpv_clips";
      };
    };

    scripts = [
      (customUtils.mkNamedScript {
        inherit pkgs;
        baseDir = "share/mpv/scripts";
        path = ./clip.js;
      })
    ];
  };
}
