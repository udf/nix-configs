{ config, lib, ... }:
let
  forwardedSystemNamespaces = [
    "systemd"
    "services"
    "environment"
    "security"
  ];

  hmSysCfg = config.home-manager.users.sam.systemConfig or { };
  unknownNamespaces = lib.subtractLists forwardedSystemNamespaces (builtins.attrNames hmSysCfg);

  forwardedSystemConfig = builtins.listToAttrs (
    map (namespace: {
      name = namespace;
      value = hmSysCfg.${namespace} or { };
    }) forwardedSystemNamespaces
  );
in
{
  config = lib.mkMerge [
    {

      assertions = [
        {
          assertion = unknownNamespaces == [ ];
          message = "Home Manager systemConfig contains unknown namespaces: ${toString unknownNamespaces}";
        }
      ];

      home-manager.users.sam = import ../../_home-manager/${config.networking.hostName}/home.nix;

      systemd.services."home-manager-sam" = {
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
      };
    }
    forwardedSystemConfig
  ];
}
