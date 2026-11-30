{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  userId = toString config.users.users.nicotine.uid;
  XDisplay = "100";
  unstablePkgs = import inputs.nixpkgs-unstable { system = pkgs.stdenv.hostPlatform.system; };
  nicotinePkg = (
    pkgs.callPackage ../../../_common/packages/nicotine-plus-gtk3.nix {
      inherit config;
      unstablePkgs = unstablePkgs;
    }
  );
  # 7.0.0 upgrade is broken, downgrade until fix is merged: https://github.com/NixOS/nixpkgs/pull/594383
  xpraPkg = pkgs.xpra.overrideAttrs (
    old:
    let
      # MARK: pinned version
      version = "6.5.6";
    in
    {
      version = version;
      __structuredAttrs = true;
      src = pkgs.fetchFromGitHub {
        owner = "Xpra-org";
        repo = "xpra";
        tag = "v${version}";
        hash = "sha256-yp38k2uKDz+3Z/sh2qDY0u9Gp3c32DsWvs9y6QOb1XE=";
      };
    }
  );
in
{
  systemd.services.xpra-nicotine = {
    description = "Xpra for nicotine";
    after = [
      "network.target"
      "backup-music.automount"
      "backup-soulseek\\x2ddownloads.automount"
    ];
    requires = [
      "backup-music.automount"
      "backup-soulseek\\x2ddownloads.automount"
    ];
    wantedBy = [ "multi-user.target" ];

    environment = {
      XDG_RUNTIME_DIR = "/run/user/${userId}";
      GTK_A11Y = "none";
    };

    serviceConfig = {
      User = "nicotine";
      Type = "simple";
      Restart = "always";
      RestartSec = 5;
      RestartMode = "direct";
      WorkingDirectory = "/home/nicotine";
      ExecStartPre = [
        "${xpraPkg}/bin/xpra list"
        "${pkgs.coreutils}/bin/rm -fr /run/user/${userId}/xpra/100"
      ];
      ExecStart = ''
        ${xpraPkg}/bin/xpra start \
          --daemon=off \
          --opengl=on \
          --clipboard=on \
          --notifications=on \
          --speaker=off \
          --mdns=no \
          --webcam=no \
          --audio=no \
          --html=off \
          --printing=no \
          --env="XDG_DATA_DIRS=${pkgs.adwaita-icon-theme}/share" \
          --env="XCURSOR_PATH=/home/nicotine/.icons:${pkgs.adwaita-icon-theme}/share/icons" \
          --env="GDK_PIXBUF_MODULE_FILE=${pkgs.librsvg.out}/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache" \
          --start-child="${nicotinePkg}/bin/nicotine --ci-mode" \
          --exit-with-children=yes \
          :${XDisplay}
      '';
      UMask = "0002";
    };
  };

  environment.etc."nicotine/plugins".source = "${./plugins}";

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
  ];

  programs.dconf.enable = true;

  networking.firewall.allowedTCPPorts = [ 2234 ];
  custom.ipset-block.exceptPorts = [ 2234 ];

  users.groups.nicotine = { };
  users.users.nicotine = {
    isNormalUser = true;
    createHome = true;
    linger = true;
    openssh.authorizedKeys.keys = config.users.users.sam.openssh.authorizedKeys.keys;
    packages = [ xpraPkg ];
    group = "nicotine";
  };
}
