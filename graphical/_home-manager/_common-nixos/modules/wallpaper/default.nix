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
          pkgs.imagemagick.out
        ];
      }
      ''
        layers="${./layers}"
        width=${toString width}
        height=${toString height}
        logo_height=$(( height * 40 / 100 ))

        mkdir -p "$out"

        # `-size WxH RSVG:` renders aspect-preserved, fitting INSIDE the given
        # box. so render each layer at its COVER-SCALED size for the target:
        # cover scale = max(target_w/native_w, target_h/native_h), preserving
        # the SVG's aspect. that way the raster covers the whole frame on both
        # axes, so the subsequent -resize only ever crops or downscales
        #  usage: cover_dims <svg> <tw> <th>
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

        # rasterize each layer with magick's built-in librsvg (RSVG) coder at
        # the cover_dims box, then scale to the frame:
        # - tiled-cats: `-resize WxH^` + `-extent` center-crops to fill.
        # - logo: `-resize xH` scales proportionally by height.
        # - vignette: `-resize WxH!` force-stretches over the full frame.
        # notes:
        # - the "RSVG:" prefix is required; IM's uses MSVG by default which doesn't handle some svgs correctly
        # - `-background none` is required to get transparent backgrounds
        magick -background none \
          -size "$(cover_dims "$layers/tiled-cats.svg" "$width" "$height")" \
          RSVG:"$layers/tiled-cats.svg" \
          -resize "$width"x"$height"^ -gravity center -extent "$width"x"$height" \
          "$out/tiled-cats.png"
        magick -background none \
          -size "$(cover_dims "$layers/logo.svg" 1 "$logo_height")" \
          RSVG:"$layers/logo.svg" \
          -resize "x$logo_height" "$out/logo.png"
        magick -background none \
          -size "$(cover_dims "$layers/vignette.svg" "$width" "$height")" \
          RSVG:"$layers/vignette.svg" \
          -resize "$width"x"$height"! "$out/vignette.png"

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
