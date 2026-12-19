{ pkgs, ... }:
{
  home.packages = [
    (pkgs.callPackage ../packages/rlabs-gemini-mcp { })
  ];
}
