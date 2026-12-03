{
  lib,
  pkgs,
  ...
}:
let
  dimScreenPkg = (pkgs.callPackage ../packages/dim-screen.nix { });
in
{
  home-manager.owner = {
    custom.swayidle.commands.dimScreen = "${lib.getExe dimScreenPkg} --alpha 0.66 --duration 10";
  };
}
