{ lib, pkgs, ... }:

let
  dragonDropX11 = pkgs.writeShellScriptBin "dragon-drop-x11" ''
    export GDK_BACKEND=x11
    exec ${lib.getExe pkgs.dragon-drop} "$@"
  '';
in
{
  home.packages = [
    pkgs.dragon-drop
    dragonDropX11
  ];

  # X11 override for dragging into applications running under xwayland-satellite
  # https://github.com/Supreeeme/xwayland-satellite/issues/133
  xdg.desktopEntries.dragon-drop-x11 = {
    name = "Dragon Drop (X11)";
    exec = "${lib.getExe dragonDropX11} %F";
    mimeType = [
      "application/octet-stream"
      "text/plain"
      "text/*"
      "image/*"
      "audio/*"
      "video/*"
      "application/*"
      "inode/directory"
    ];
  };
}
