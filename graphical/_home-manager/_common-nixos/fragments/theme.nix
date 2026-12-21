{
  osConfig,
  config,
  pkgs,
  lib,
  ...
}:
let
  inherit (osConfig.custom.catppuccin) flavor accent;
  kdeSchemeName = "Catppuccin${lib.toSentenceCase flavor}${lib.toSentenceCase accent}";
  catppuccinKdePkg = pkgs.catppuccin-kde.override {
    flavour = [ flavor ];
    accents = [ accent ];
  };
  gtkThemePkg = pkgs.colloid-gtk-theme.override {
    # theme: default, purple, pink, red, orange, yellow, green, teal, grey
    themeVariants = [ "purple" ];
    # color: dark (Mocha) or light (Latte)
    colorVariants = [ "dark" ];
    sizeVariants = [ "compact" ];
    tweaks = [ "catppuccin" ];
  };

  gtkThemeNames = lib.filter (name: !lib.hasSuffix "dpi" name) (
    builtins.attrNames (builtins.readDir "${gtkThemePkg}/share/themes")
  );
  gtkThemeName = builtins.elemAt gtkThemeNames 0;
in
{
  assertions = [
    {
      assertion = builtins.length gtkThemeNames == 1;
      message = "expected exactly one theme dir in ${gtkThemePkg}/share/themes, got: ${lib.concatStringsSep ", " gtkThemeNames}";
    }
  ];

  catppuccin = {
    kvantum = {
      enable = true;
      inherit flavor accent;
    };
    qt5ct = {
      enable = true;
      inherit flavor accent;
    };
  };

  home.pointerCursor = {
    enable = true;
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
    x11 = {
      enable = true;
      defaultCursor = "Adwaita";
    };
    gtk.enable = true;
  };

  home.packages =
    with pkgs;
    [
      config.gtk.iconTheme.package
      config.gtk.theme.package
      kdePackages.qtstyleplugin-kvantum
      libsForQt5.qtstyleplugin-kvantum
      kdePackages.breeze
    ]
    ++ osConfig.custom.icons.iconPackages;

  gtk = {
    colorScheme = "dark";
    enable = true;
    theme = {
      name = gtkThemeName;
      package = gtkThemePkg;
    };
    gtk3 = {
      extraConfig.gtk-application-prefer-dark-theme = true;
    };
    gtk4.theme = config.gtk.theme;
  };

  xdg.configFile = {
    "gtk-4.0/assets".source = "${gtkThemePkg}/share/themes/${gtkThemeName}/gtk-4.0/assets";
    "gtk-4.0/gtk.css".source = "${gtkThemePkg}/share/themes/${gtkThemeName}/gtk-4.0/gtk.css";
    "gtk-4.0/gtk-dark.css".source = "${gtkThemePkg}/share/themes/${gtkThemeName}/gtk-4.0/gtk-dark.css";
  };

  home.sessionVariables = {
    GTK_THEME = config.gtk.theme.name;
  };

  qt =
    let
      qtctSettings = {
        Appearance = {
          style = "kvantum";
          icon_theme = config.gtk.iconTheme.name;
        };
        Fonts = {
          # TODO: maybe use Adwaita Sans?
          general = ''"Roboto,11"'';
          fixed = ''"Hack Nerd Font,10"'';
        };
      };
    in
    {
      enable = true;
      platformTheme.name = "qtct";
      style.name = "kvantum";
      qt5ctSettings = qtctSettings;

      qt6ctSettings = lib.mkMerge [
        qtctSettings
        {
          Appearance = {
            custom_palette = true;
            color_scheme_path = config.qt.qt5ctSettings.Appearance.color_scheme_path;
          };
        }
      ];
    };

  xdg.dataFile."color-schemes/${kdeSchemeName}.colors".source =
    "${catppuccinKdePkg}/share/color-schemes/${kdeSchemeName}.colors";

  # merge colours into ~/.config/kdeglobals
  home.activation.kdeglobalsColorScheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    kdeglobals="$HOME/.config/kdeglobals"
    crudini="${lib.getExe pkgs.crudini}";

    if [ -f "$kdeglobals" ]; then
      "$crudini" --get "$kdeglobals" | while IFS= read -r section; do
        case "$section" in
          Colors:*|WM)
            run "$crudini" --del "$kdeglobals" "$section"
            ;;
        esac
      done
    fi

    run "$crudini" --set "$kdeglobals" UiSettings ColorScheme "${kdeSchemeName}"
    run "$crudini" --set "$kdeglobals" General ColorScheme "${kdeSchemeName}"
    run "$crudini" --merge "$kdeglobals" < "${catppuccinKdePkg}/share/color-schemes/${kdeSchemeName}.colors"
  '';
}
