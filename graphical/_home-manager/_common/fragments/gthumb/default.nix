{ pkgs, ... }:
let
  gthumbPkg = pkgs.gthumb.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./fix-browser-mouse-buttons.patch ];
  });
in
{
  namedPackages.gthumb = gthumbPkg;
  xdg.mimeApps.defaultApplicationPackages = [ gthumbPkg ];
}
