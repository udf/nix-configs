{ config, ... }:

{
  programs.ccache = {
    enable = true;
    cacheDir = "/var/cache/ccache";
  };

  nix.settings.extra-sandbox-paths = [
    config.programs.ccache.cacheDir
  ];
}
