{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.custom.file-places;

  inherit (lib)
    mkIf
    mkOption
    types
    ;

  bookmarkType = types.submodule {
    options = {
      path = mkOption {
        type = types.str;
        example = "/home/sam/Documents";
        description = "Local path to bookmark.";
      };
      name = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Display name; defaults to the basename of `path`.";
      };
      icon = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "folder-documents";
        description = "Icon name for the KDE places entry (freedesktop icon name).";
      };
    };
  };

  bookmarks = map (b: {
    inherit (b) path icon;
    name = if b.name == null then baseNameOf b.path else b.name;
  }) cfg.bookmarks;

  # GTK4 also reads bookmarks from the gtk-3.0 dir
  gtkBookmarks = lib.concatMapStrings (b: "file://${b.path} ${b.name}\n") bookmarks;

  # KDE apps write to user-places.xbel at runtime, so it stays a real file
  # and our tagged entries are merged in at activation (see merge.py)
  xbelEscape = lib.escapeXML;
  xbelBookmarks = lib.concatMapStrings (
    b:
    let
      iconTag = lib.optionalString (b.icon != null) ''
        <bookmark:icon name="${xbelEscape b.icon}"/>
      '';
    in
    ''
      <bookmark href="file://${b.path}">
        <title>${xbelEscape b.name}</title>
        <info>
          <metadata owner="http://freedesktop.org">
      ${iconTag}          </metadata>
          <metadata owner="${cfg.kdeMerge.metadataOwner}">
            <${cfg.kdeMerge.metadataPrefix}:managed>true</${cfg.kdeMerge.metadataPrefix}:managed>
          </metadata>
        </info>
      </bookmark>
    ''
  ) bookmarks;

  desiredXbel = ''
    <?xml version="1.0" encoding="UTF-8"?>
    <xbel version="1.0"
          xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks"
          xmlns:${cfg.kdeMerge.metadataPrefix}="${cfg.kdeMerge.metadataOwner}">
    ${xbelBookmarks}    </xbel>
  '';

  mergeScript = pkgs.writers.writePython3Bin "merge-user-places-xbel" {
    flakeIgnore = [
      "E501"
      "E111"
    ];
  } (builtins.readFile ./merge.py);
in
{
  options.custom.file-places = {
    bookmarks = mkOption {
      type = types.listOf bookmarkType;
      default = [ ];
      example = [
        { path = "/home/sam/Documents"; }
        {
          path = "/mnt/media";
          name = "Media";
          icon = "folder-remote";
        }
      ];
      description = ''
        Bookmarks shown in file choosers / pickers of GTK and KDE applications.
        KDE entries are merged into the (writable) user-places.xbel, see
        `kdeMerge.enable`.
      '';
    };

    kdeMerge = {
      enable = mkOption {
        type = types.bool;
        default = false;
        description = ''
          Merge bookmarks into ~/.local/share/user-places.xbel at activation
          instead of replacing the file. Required when KDE apps write to it
          at runtime (kdenlive does).
        '';
      };
      metadataOwner = mkOption {
        type = types.str;
        default = "https://github.com/sam/nix-configs";
        description = "Metadata owner URI used to tag entries we manage.";
      };
      metadataPrefix = mkOption {
        type = types.str;
        default = "nixcfg";
        description = "XML namespace prefix for the metadata owner.";
      };
    };
  };

  config = mkIf (bookmarks != [ ]) {
    xdg.configFile."gtk-3.0/bookmarks".text = gtkBookmarks;

    assertions = [
      {
        assertion = cfg.kdeMerge.metadataPrefix != "kdepriv" && cfg.kdeMerge.metadataPrefix != "bookmark";
        message = "custom.file-places.kdeMerge.metadataPrefix must not collide with the bookmark/kdepriv namespaces";
      }
    ];

    home.activation.mergeUserPlacesXbel = mkIf cfg.kdeMerge.enable (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${lib.escapeShellArg "${mergeScript}/bin/merge-user-places-xbel"} \
          ${lib.escapeShellArg "${pkgs.writeText "desired-user-places.xbel" desiredXbel}"} \
          ${lib.escapeShellArg config.home.homeDirectory + "/.local/share/user-places.xbel"} \
          ${lib.escapeShellArg cfg.kdeMerge.metadataPrefix}
      ''
    );
  };
}
