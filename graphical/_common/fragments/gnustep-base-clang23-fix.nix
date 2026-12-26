{
  pkgs,
  lib,
  ...
}:
let
  # Backport of https://github.com/NixOS/nixpkgs/pull/607236 (gnustep-base Clang 23 fix)
  clang23Fixes = [
    {
      url = "https://github.com/gnustep/libs-base/commit/bace6f54fd5fb882cb3adc79c87cc82d5c6d9c70.patch";
      hash = "sha256-+dYOpMulyB2A4O2yILrE0EhrerEmhmN1jY4xwgdxcYo=";
    }
    {
      url = "https://github.com/gnustep/libs-base/commit/4a61eee44f537e5f83f68d447c29a6e5b6e40fdc.patch";
      hash = "sha256-f3v4JxHnUnIoyfecXx4B051OKyWXLLpHrUZbP9N4WYI=";
    }
  ];

  # Once the PR lands upstream, double-applying these patches fails patchPhase,
  # so remove this fragment when the build breaks.
in
{
  nixpkgs.overlays = [
    (final: prev: {
      gnustep-base = prev.gnustep-base.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ map (fix: final.fetchpatch fix) clang23Fixes;
      });
    })
  ];
}
