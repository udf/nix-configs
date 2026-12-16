{ pkgs, ... }:
let
  mcp-zoekt = pkgs.callPackage ../packages/mcp-zoekt.nix { };
in
{
  home.packages = [
    mcp-zoekt
  ];
}
