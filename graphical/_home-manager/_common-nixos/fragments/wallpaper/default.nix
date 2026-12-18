{ pkgs, lib, ... }:
let
  wallpaperPng =
    pkgs.runCommandLocal "wallpaper-png"
      {
        nativeBuildInputs = [
          pkgs.imagemagick
          pkgs.xmlstarlet
        ];
      }
      ''
        svg="${./wallpaper.svg}"

        # read width/height straight off the top-level <svg> element
        dims="$(xmlstarlet sel -t -v '//*[local-name()="svg"]/@width' "$svg")x$(xmlstarlet sel -t -v '//*[local-name()="svg"]/@height' "$svg")"

        mkdir -p "$out"

        magick -background none \
          "$svg" \
          -resize "''${dims}!" \
          -strip \
          "$out/wallpaper.png"
      '';
in
{
  systemd.user.services.swaybg = {
    Unit = {
      Description = "swaybg wallpaper daemon";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.swaybg} -m fill -i ${wallpaperPng}/wallpaper.png";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
