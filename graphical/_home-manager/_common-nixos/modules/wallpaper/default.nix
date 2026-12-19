{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.tiled-cats-wallpaper;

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
          pkgs.xmlstarlet
        ];
      }
      ''
        layers="${./layers}"
        width=${toString width}
        height=${toString height}
        logo_height=$(( height * 40 / 100 ))

        # read the tiled layer's native resolution straight off its top-level
        # <svg> element, then compute a cover scale factor: rasterize at (or
        # just above) the target size while preserving that aspect, so magick
        # only has to crop instead of resampling.
        tile_svg="$layers/tiled-cats.svg"
        tiled_cats_w=$(xmlstarlet sel -t -v '//*[local-name()="svg"]/@width' "$tile_svg")
        tiled_cats_h=$(xmlstarlet sel -t -v '//*[local-name()="svg"]/@height' "$tile_svg")
        # cover scale = max(width/tiled_cats_w, height/tiled_cats_h)
        w_from_h=$(( (tiled_cats_w * height + tiled_cats_h - 1) / tiled_cats_h ))
        h_from_w=$(( (tiled_cats_h * width + tiled_cats_w - 1) / tiled_cats_w ))
        tile_width=$(( width > w_from_h ? width : w_from_h ))
        tile_height=$(( height > h_from_w ? height : h_from_w ))

        mkdir -p "$out"

        # rasterize with rsvg-convert directly at the target resolution; IM's
        # SVG decoding is broken in the sandbox and renders these layers white.
        # -b none keeps the background transparent for the alpha multiply.
        # passing both -w and -h stretches to exactly those dimensions.
        rsvg-convert -b none \
          -w "$tile_width" -h "$tile_height" \
          "$layers/tiled-cats.svg" -o "$out/tiled-cats.png"
        rsvg-convert -h "$logo_height" "$layers/logo.svg" -o "$out/logo.png"
        rsvg-convert \
          -w "$width" -h "$height" \
          "$layers/vignette.svg" -o "$out/vignette.png"

        magick \
          -size "$width"x"$height" xc:'#11111b' \
          \( "$out/tiled-cats.png" \
               -gravity center -background none -extent "$width"x"$height" \
               -alpha set -channel A -evaluate Multiply 0.15 +channel \) \
          -compose Over -composite \
          "$out/logo.png" \
          -gravity center -compose Over -composite \
          \( "$out/vignette.png" \) \
          -compose Over -composite \
          -strip \
          "$out/wallpaper.png"
      '';

  perMonitorArgs = lib.concatMap (
    name:
    let
      res = cfg.monitors.${name};
    in
    lib.optionals (res != null) [
      "--output"
      name
      "--image"
      "${mkWallpaper res}/wallpaper.png"
    ]
  ) (lib.attrNames cfg.monitors);

  fallbackArgs = lib.optionals cfg.generateFallback [
    "--output"
    "*"
    "--image"
    "${mkWallpaper { }}/wallpaper.png"
  ];

  swaybgCmd = builtins.concatStringsSep " " (
    map lib.escapeShellArg (
      [
        "${lib.getExe pkgs.swaybg}"
        "--mode"
        "fill"
      ]
      ++ perMonitorArgs
      ++ fallbackArgs
    )
  );
in
{
  options.custom.tiled-cats-wallpaper = {
    enable = lib.mkEnableOption "swaybg wallpaper daemon for the tiled cats wallpaper";

    generateFallback = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Whether to generate the 5040x2160 fallback wallpaper and pass the
        corresponding --output '*' argument. When true (the default), a
        fallback is generated so external/unconfigured monitors get a
        wallpaper too.
      '';
    };

    monitors = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.nullOr (
          lib.types.submodule (
            { ... }: {
              options = {
                width = lib.mkOption {
                  type = lib.types.int;
                  description = "Monitor width in pixels";
                };
                height = lib.mkOption {
                  type = lib.types.int;
                  description = "Monitor height in pixels";
                };
              };
            }
          )
        )
      );
      default = { };
      description = ''
        Per-output wallpaper resolutions, keyed by sway output name (e.g.
        "DP-1"). Each monitor gets a wallpaper rendered at its dimensions.
        Set an entry to null to skip it. Monitors without an entry fall back
        to the default 5040x2160 wallpaper via --output '*'.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.user.services.swaybg = {
      Unit = {
        Description = "swaybg wallpaper daemon";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
        ConditionEnvironment = [ "WAYLAND_DISPLAY" ];
        Requisite = [ config.wayland.systemd.target ];
      };
      Service = {
        ExecStart = swaybgCmd;
        Restart = "on-failure";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
