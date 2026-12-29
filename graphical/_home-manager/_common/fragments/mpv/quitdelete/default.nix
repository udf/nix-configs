{
  pkgs,
  customUtils,
  ...
}:
{
  home.packages = with pkgs; [
    python3Packages.send2trash
  ];

  programs.mpv = {
    scripts = [
      (customUtils.mkNamedScript {
        inherit pkgs;
        baseDir = "share/mpv/scripts";
        path = ./quitdelete.js;
      })
    ];
  };
}
