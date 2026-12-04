{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.custom.icons;

  # share/icons/Papirus/16x16/symbolic/apps/display-symbolic.svg
  findIconPath =
    name:
    let
      candidates =
        lib.mapCartesianProduct
          (
            {
              theme,
              pkg,
              size,
              majorCat,
              cat,
              ext,
            }:
            "${pkg}/share/icons/${theme}/${size}${majorCat}/${cat}/${name}.${ext}"
          )
          {
            theme = cfg.themePriority;
            pkg = cfg.iconPackages;
            size = [
              "scalable"
              "64x64"
              "48x48"
              "32x32"
              "24x24"
              "22x22"
              "16x16"
            ];
            majorCat = [
              "/symbolic"
              "/"
            ];
            cat = [
              "apps"
              "devices"
              "places"
              "categories"
              "mimetypes"
              "status"
              "actions"
              "emblems"
              "ui"
            ];
            ext = [
              "svg"
              "png"
            ];
          };
      found = lib.findFirst builtins.pathExists null candidates;
    in
    if found != null then
      found
    else
      throw "Icon '${name}' not found in themes: ${toString cfg.themePriority}";
in
{
  options.custom.icons = {
    iconPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = with pkgs; [
        (catppuccin-papirus-folders.override {
          inherit (config.custom.catppuccin) flavor accent;
        })
        adwaita-icon-theme
        hicolor-icon-theme
        kdePackages.breeze-icons
      ];
      description = "Icon theme packages searched by findIconPath.";
    };

    themePriority = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "Papirus-Dark"
        "Papirus"
        "Adwaita"
        "breeze-dark"
        "breeze"
        "hicolor"
      ];
      description = "Icon themes in lookup priority order.";
    };

    findIconPath = lib.mkOption {
      type = lib.types.raw;
      description = "Return the first available path for an icon name.";
    };
  };

  config = {
    custom.icons.findIconPath = findIconPath;
    environment.systemPackages = cfg.iconPackages;
  };
}
