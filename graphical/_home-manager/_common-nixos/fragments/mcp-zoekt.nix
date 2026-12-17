{ pkgs, ... }:
let
  mcp-zoekt = pkgs.callPackage ../packages/mcp-zoekt { };
in
{
  home.packages = [
    mcp-zoekt
  ];
}
