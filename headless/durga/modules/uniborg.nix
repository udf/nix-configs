{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib)
    mapAttrs'
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  cfg = config.services.uniborg;

  userOptions =
    { name, config, ... }:
    {
      options = {
        enable = mkEnableOption "this borg";
        extraPackages = mkOption {
          default = [ ];
          description = ''
            Additional packages to make available to this borg.
          '';
          type = types.listOf types.package;
        };
        extraPythonPackages = mkOption {
          default = _: [ ];
          defaultText = "_: [ ]";
          description = ''
            Additional Python packages to make available to this borg.
          '';
          type = types.functionTo (types.listOf types.package);
        };
        name = mkOption {
          default = name;
          description = "Name of this borg.";
          type = types.str;
        };
        python = mkOption {
          default = pkgs.python3;
          defaultText = "pkgs.python3";
          description = "Python package to use.";
          type = types.package;
        };
        telethon = mkOption {
          default = ps: ps.telethon;
          defaultText = "ps: ps.telethon";
          description = "Telethon package to use.";
          type = types.functionTo types.package;
        };
        user = mkOption {
          default = config.name;
          description = ''
            User account under which this borg runs. Defaults to this borg's
            name.
          '';
          type = types.str;
        };
        subdir = mkOption {
          default = "uniborg";
          description = ''
            Subdirectory (of user's home) in which this borg runs. Defaults to "uniborg"
          '';
          type = types.str;
        };
      };
    };

  borg-service =
    {
      enable,
      extraPackages,
      extraPythonPackages,
      name,
      python,
      telethon,
      user,
      subdir,
      ...
    }:
    let
      python-pkg = python.withPackages (
        ps:
        [
          (telethon ps)
          ps.jsonpickle
        ]
        ++ (extraPythonPackages ps)
      );
    in
    {
      name = "uniborg-${name}";
      value = {
        inherit enable;
        description = "${user}'s borg (${name})";
        after = [ "network.target" ];
        wantedBy = [ "multi-user.target" ];

        path = [ python-pkg ] ++ extraPackages;

        serviceConfig = {
          WorkingDirectory = "/home/${user}/${subdir}";
          ExecStart = "${python-pkg}/bin/python stdborg.py";
          Restart = "always";
          User = "${user}";
        };
      };
    };
in
{
  options.services.uniborg = {
    enable = mkEnableOption "uniborg";
    users = mkOption {
      default = { };
      description = "Set of users with uniborg services.";
      type = types.attrsOf (types.submodule userOptions);
    };
  };

  config = mkIf cfg.enable {
    systemd.services = mapAttrs' (_: borg-service) cfg.users;
  };
}
