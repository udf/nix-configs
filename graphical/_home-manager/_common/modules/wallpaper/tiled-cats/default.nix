{ pkgs, lib }:

let
  inherit (lib) escapeShellArg;

  # disable geometry-changing plugins to keep the render pixel-identical
  svgoConfig = pkgs.writeText "svgo-config.mjs" ''
    export default {
      plugins: [
        {
          name: "preset-default",
          overrides: {
            convertShapeToPath: false,
            mergePaths: false,
            minifyStyles: false,
            cleanupIDs: false,
          },
        },
      ],
    };
  '';

  genScript = ./gen-tiled-cats.py;

  mkSvgoCli = extraArgs: "${pkgs.svgo}/bin/svgo --config=${svgoConfig} ${extraArgs}";

  # svgo needs a writable copy: store inputs are read-only
  cleanTile = pkgs.runCommand "cat-tile.min.svg" { nativeBuildInputs = [ pkgs.svgo ]; } ''
    cp ${escapeShellArg ./cat-tile.svg} cat-tile.svg
    # -- separates -o's variadic output list from the inputs
    ${mkSvgoCli "-o cat-tile.min.svg --"} cat-tile.svg
    cp cat-tile.min.svg "$out"
  '';
in

{
  mkTiledCats =
    {
      width,
      height,
      scale ? 1.0,
    }:
    let
      name = "tiled-cats-${toString width}x${toString height}s${toString scale}";
    in
    pkgs.runCommand name
      {
        nativeBuildInputs = [
          pkgs.imagemagick.out
          pkgs.python3
        ];
      }
      ''
        mkdir -p "$out"

        cp ${cleanTile} cat-tile.min.svg

        ${pkgs.python3}/bin/python3 ${escapeShellArg genScript} \
            --width ${toString width} \
            --height ${toString height} \
            --scale ${toString scale} \
            --input cat-tile.min.svg \
            --output lattice.svg

        magick -background none RSVG:lattice.svg "$out/tiled-cats.png"
      '';
}
