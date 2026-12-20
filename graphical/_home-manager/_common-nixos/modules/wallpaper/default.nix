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

  mkTiledCats = (import ./tiled-cats { inherit pkgs lib; }).mkTiledCats;

  # assume 100 dpi when the physical size is unknown
  inferredDiagonalIn =
    { width, height }:
    math.sqrt (width * width + height * height) / 100.0;

  mkWallpaper =
    {
      width,
      height,
      diagonalSize,
    }:
    let
      dpi = math.round (math.sqrt (width * width + height * height) / diagonalSize * 100) / 100.0;
      tiledCats = mkTiledCats {
        inherit width height;
        scale = dpi / 150.0;
      };
    in
    pkgs.runCommand "wallpaper-${toString width}x${toString height}-${toString dpi}dpi"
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

        # cover_dims <svg> <tw> <th>: smallest size that covers tw x th
        cover_dims() {
          local dims w h wf hf cw ch
          dims=$(magick identify -format "%wx%h" "RSVG:$1")
          w=''${dims%x*}
          h=''${dims#*x}
          wf=$(( (w * $3 + h - 1) / h ))
          hf=$(( (h * $2 + w - 1) / w ))
          cw=$(( $2 > wf ? $2 : wf ))
          ch=$(( $3 > hf ? $3 : hf ))
          echo "''${cw}x''${ch}"
        }

        cp "${tiledCats}/tiled-cats.png" "$out/tiled-cats.png"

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
      diagonalSize = lib.defaultTo (inferredDiagonalIn { inherit (res) width height; }) res.diagonalSize;
    in
    [
      "--output"
      name
      "--mode"
      "fill"
      "--image"
      "${mkWallpaper (res // { inherit diagonalSize; })}/wallpaper.png"
    ]
  ) (lib.attrNames cfg.monitors);

  fallbackArgs = lib.optionals cfg.generateFallback [
    "--output"
    "*"
    "--mode"
    "fill"
    "--image"
    "${
      mkWallpaper {
        width = 5040;
        height = 2160;
        diagonalSize = 32;
      }
    }/wallpaper.png"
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
        Monitors without an entry fall back to the default 5040x2160
        wallpaper via --output '*' (see generateFallback).
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    warnings = lib.concatMap (
      name:
      let
        res = cfg.monitors.${name};
        inferredDiag = toString (inferredDiagonalIn {
          inherit (res) width height;
        });
      in
      lib.optionals (res.diagonalSize == null) [
        "custom.tiled-cats-wallpaper: monitor '${name}' (${toString res.width}x${toString res.height}) has no diagonalSize set; assuming 100 dpi (inferred diagonal size: ${inferredDiag} in)"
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
