{
  inputs,
  pkgs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  niriPkg = inputs.niri-personal.packages.${system}.default.overrideAttrs (oldAttrs: {
    dontStrip = true;
  });
in
{
  wayland.windowManager.niri = {
    package = niriPkg;
  };
}
