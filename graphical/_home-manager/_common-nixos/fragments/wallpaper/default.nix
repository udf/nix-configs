{ pkgs, lib, ... }:
let
  mkWallpaper =
    {
      width ? 5040,
      height ? 2160,
    }:
    pkgs.runCommand "wallpaper-${toString width}x${toString height}"
      {
        nativeBuildInputs = [
          # use the `out` outputs explicitly - nativeBuildInputs would
          # only pull librsvg's `dev` output, leaving rsvg-convert off PATH and
          # making IM fall back to its broken inkscape svg delegate (but it's broken anyways lol)
          pkgs.imagemagick.out
          pkgs.librsvg.out
        ];
      }
      ''
        layers="${./layers}"
        logo_height=$(( ${toString height} * 35 / 100 ))

        mkdir -p "$out"

        # rasterize with rsvg-convert first: inside the build sandbox,
        # IM's SVG decoding falls through to its internal MSVG renderer (the
        # rsvg delegate isn't honored there), which renders these layers white.
        # thanks imagemagick, very cool
        rsvg-convert "$layers/tiled-cats.svg" -o "$out/cats.png"
        rsvg-convert "$layers/logo.svg" -o "$out/logo.png"
        rsvg-convert "$layers/vignette.svg" -o "$out/vignette.png"

        magick \
          -size "${toString width}x${toString height}" xc:'#11111b' \
          \( "$out/cats.png" \
               -resize "${toString width}x${toString height}" \
               -alpha set -channel A -evaluate Multiply 0.15 +channel \) \
          -compose Over -composite \
          \( "$out/logo.png" -resize "x''${logo_height}" \) \
          -gravity center -compose Over -composite \
          \( "$out/vignette.png" -resize "${toString width}x${toString height}!" \) \
          -compose Over -composite \
          -strip \
          "$out/wallpaper.png"
      '';

  wallpaperPng = mkWallpaper { };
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
