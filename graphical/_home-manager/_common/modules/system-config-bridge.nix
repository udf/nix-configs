{ lib, ... }:
{
  options.systemConfig = lib.mkOption {
    type = lib.types.attrsOf (lib.types.lazyAttrsOf lib.types.unspecified);
    default = { };
    description = "Bridge for NixOS system-level options set from home-manager fragments.";
  };
}
