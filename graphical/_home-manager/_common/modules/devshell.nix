{ lib, ... }:

{
  options.custom.devShell = {
    packageFns = lib.mkOption {
      type = lib.types.listOf (lib.types.functionTo (lib.types.listOf lib.types.package));
      default = [ ];
      description = "Package functions to include in the top-level development shell.";
    };

    pythonPackageFns = lib.mkOption {
      type = lib.types.listOf (lib.types.functionTo (lib.types.listOf lib.types.package));
      default = [ ];
      description = "Python package functions to include in the top-level development shell.";
    };
  };
}
