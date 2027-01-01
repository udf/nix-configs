{
  config,
  inputs,
  customUtils,
  hostName,
  lib,
  ...
}:
let
  inherit (customUtils) listImportables;
in
{
  imports = [
    (lib.mkAliasOptionModule [ "home-manager" "owner" ] [ "home-manager" "users" "sam" ])
  ]
  ++ listImportables [
    (inputs.self + /graphical/_common/home-fragments)
    (inputs.self + /graphical/${hostName}/home-fragments)
  ];

  custom.devShell = {
    packageFns = config.home-manager.owner.custom.devShell.packageFns;
    pythonPackageFns = config.home-manager.owner.custom.devShell.pythonPackageFns;
  };

  # https://github.com/nix-community/home-manager/issues/10203
  systemd.services."home-manager-sam".environment.GIO_USE_VFS = "local";

  home-manager.owner =
    { ... }:
    {
      imports = listImportables [
        (inputs.self + /graphical/_home-manager/_common/fragments)
        (inputs.self + /graphical/_home-manager/_common/modules)
        (inputs.self + /graphical/_home-manager/${hostName}/fragments)
      ];

      programs.zsh-config.enable = false;

      home.username = "sam";
      home.homeDirectory = "/home/sam";

      # This value determines the Home Manager release that your configuration is
      # compatible with. This helps avoid breakage when a new Home Manager release
      # introduces backwards incompatible changes.
      #
      # You should not change this value, even if you update Home Manager. If you do
      # want to update the value, then make sure to first check the Home Manager
      # release notes.
      home.stateVersion = "25.11"; # Please read the comment before changing.
    };
}
