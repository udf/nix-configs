{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.tiled-cats-wallpaper;
  math = inputs.nix-math.lib.math;

  mkWallpaper =
    {
      width ? 5040,
      height ? 2160,
      diagonalSize ? null,
    }:
    let
      dpi =
        if diagonalSize == null then
          100
        else
          let
            diagPx = math.sqrt (width * width + height * height);
          in
          math.round (diagPx / diagonalSize * 100) / 100.0;
      scaleRatio = dpi / 100.0;
    in
    pkgs.runCommand
      "wallpaper-${toString width}x${toString height}${
        lib.optionalString (diagonalSize != null) "-d${toString diagonalSize}in"
      }"
      {
        nativeBuildInputs = [
          pkgs.imagemagick.out
        ];
      }
      ''
        layers="${./layers}"
        width=${toString width}
        height=${toString height}
        logo_height=$(( height * 40 / 100 ))
        scale_ratio=${toString scaleRatio}

        mkdir -p "$out"

        # cover_dims <svg> <tw> <th>: render an svg aspect-preserved at its
        # cover scale for the target, so the raster covers the whole frame on
        # both axes and the subsequent -resize only crops or downscales.
        cover_dims() {
          local dims w h wf hf cw ch
          dims=$(magick identify -format "%wx%h" "RSVG:$1")
          w=''${dims%x*}
          h=''${dims#*x}
          # width needed if height-limited; height needed if width-limited:
          wf=$(( (w * $3 + h - 1) / h ))
          hf=$(( (h * $2 + w - 1) / w ))
          cw=$(( $2 > wf ? $2 : wf ))
          ch=$(( $3 > hf ? $3 : hf ))
          echo "''${cw}x''${ch}"
        }
        cats_dims=$(magick identify -format "%wx%h" "RSVG:$layers/tiled-cats.svg")
        cats_w=''${cats_dims%x*}
        cats_h=''${cats_dims#*x}
        # scale the tiles by exactly scale_ratio so they keep the same
        # physical size on every monitor; if that still leaves the svg
        # smaller than the target, bump by the cover factor to avoid gaps.
        cat_scale=$(awk -v r="$scale_ratio" -v w="$cats_w" -v h="$cats_h" \
          -v tw="$width" -v th="$height" 'BEGIN {
            sw = w * r; sh = h * r;
            cover = (tw / sw > th / sh) ? tw / sw : th / sh;
            printf "%.6f", (cover > 1) ? r * cover : r;
          }')
        cats_pct=$(awk -v s="$cat_scale" 'BEGIN { printf "%.0f", s * 100 }')

        # rasterize each layer with magick's built-in librsvg (RSVG) coder
        # (the RSVG: prefix is required; the default MSVG coder mishandles
        # some svgs):
        # - tiled-cats: rendered at native size, then resized by scale_ratio
        #   and center-cropped to the frame.
        # - logo: `-resize xH` scales proportionally by height.
        # - vignette: `-resize WxH!` force-stretches over the full frame.
        magick -background none \
          -size "$cats_w"x"$cats_h" \
          RSVG:"$layers/tiled-cats.svg" \
          -resize "$cats_pct%" \
          -gravity center -extent "$width"x"$height" \
          "$out/tiled-cats.png"
        magick -background none \
          -size "$(cover_dims "$layers/logo.svg" 1 "$logo_height")" \
          RSVG:"$layers/logo.svg" \
          -resize "x$logo_height" "$out/logo.png"
        magick -background none \
          -size "$(cover_dims "$layers/vignette.svg" "$width" "$height")" \
          RSVG:"$layers/vignette.svg" \
          -resize "$width"x"$height"! "$out/vignette.png"

        # final composite: dimmed tiled-cats over the base color, then the
        # centered logo, then the vignette on top.
        magick \
          -size "$width"x"$height" xc:'#11111b' \
          \( "$out/tiled-cats.png" \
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
    [
      "--output"
      name
      "--mode"
      "fill"
      "--image"
      "${mkWallpaper res}/wallpaper.png"
    ]
  ) (lib.attrNames cfg.monitors);

  fallbackArgs = lib.optionals cfg.generateFallback [
    "--output"
    "*"
    "--mode"
    "fill"
    "--image"
    "${mkWallpaper { }}/wallpaper.png"
  ];

  swaybgCmd = builtins.concatStringsSep " " (
    map lib.escapeShellArg (
      [
        "${lib.getExe pkgs.swaybg}"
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
              diagonalSize = lib.mkOption {
                type = lib.types.nullOr lib.types.numbers.positive;
                default = null;
                description = ''
                  Physical screen diagonal size in inches, used for dpi-aware
                  scaling of the tiled-cats layer.
                '';
              };
            };
          }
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
    warnings = lib.concatMap (
      name:
      let
        res = cfg.monitors.${name};
        inferredDiag =
          if res == null then
            null
          else
            let
              diagPx = math.sqrt (res.width * res.width + res.height * res.height);
            in
            lib.fixedWidthNumber 9 (diagPx / 100.0);
      in
      lib.optionals (res != null && res.diagonalSize == null) [
        "custom.tiled-cats-wallpaper: monitor '${name}' (${toString res.width}x${toString res.height}) has no diagonalSize set; assuming 100 dpi (inferred diagonal size: ${toString inferredDiag} in)"
      ]
    ) (lib.attrNames cfg.monitors);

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
