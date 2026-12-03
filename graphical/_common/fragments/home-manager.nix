{
  inputs,
  config,
  lib,
  ...
}:
{
  imports = [
    (lib.mkAliasOptionModule [ "home-manager" "owner" ] [ "home-manager" "users" "sam" ])
  ];

  home-manager.owner = import (
    inputs.self + /graphical/_home-manager/${config.networking.hostName}/home.nix
  );
}
