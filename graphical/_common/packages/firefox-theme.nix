# Firefox Color themes generated from a catppuccin palette. Slot mapping
# mirrors catppuccin/firefox main.js so palette overrides flow through.
{ lib, pkgs }:
let
  # firefox color slot -> palette color name ("accent" resolves per-theme)
  slots = {
    toolbar = "base";
    toolbar_text = "text";
    frame = "crust";
    tab_background_text = "text";
    toolbar_field = "mantle";
    toolbar_field_text = "text";
    tab_line = "accent";
    popup = "base";
    popup_text = "text";
    button_background_active = "overlay0";
    frame_inactive = "crust";
    icons_attention = "accent";
    icons = "accent";
    ntp_background = "crust";
    ntp_text = "text";
    popup_border = "accent";
    popup_highlight_text = "text";
    popup_highlight = "overlay0";
    sidebar_border = "accent";
    sidebar_highlight_text = "crust";
    sidebar_highlight = "accent";
    sidebar_text = "text";
    sidebar = "base";
    tab_background_separator = "accent";
    tab_loading = "accent";
    tab_selected = "base";
    tab_text = "text";
    toolbar_bottom_separator = "base";
    toolbar_field_border_focus = "accent";
    toolbar_field_border = "base";
    toolbar_field_focus = "base";
    toolbar_field_highlight_text = "base";
    toolbar_field_highlight = "accent";
    toolbar_field_separator = "accent";
    toolbar_vertical_separator = "accent";
  };

  rgb =
    hex:
    let
      h = lib.removePrefix "#" hex;
    in
    {
      r = lib.fromHexString (builtins.substring 0 2 h);
      g = lib.fromHexString (builtins.substring 2 2 h);
      b = lib.fromHexString (builtins.substring 4 2 h);
    };

  # slotOverrides: slot -> palette color name or raw "#rrggbb"
  mkThemeJson =
    {
      title ? null,
      paletteHex,
      accent ? "mauve",
      slotOverrides ? { },
    }:
    let
      mapping = slots // slotOverrides;
      resolveColor =
        colorName:
        if lib.hasPrefix "#" colorName then
          colorName
        else
          paletteHex.${if colorName == "accent" then accent else colorName};
    in
    builtins.toJSON (
      {
        colors = lib.mapAttrs (_slot: colorName: rgb (resolveColor colorName)) mapping;
        images = {
          additional_backgrounds = [ "./bg-000.svg" ];
          custom_backgrounds = [ ];
        };
      }
      // lib.optionalAttrs (title != null) {
        inherit title;
      }
    );

  # Regenerate themes.json entries for listed flavors; others keep upstream.
  # originalSources is the catppuccin package set; its firefox derivation
  # output carries themes.json (flavor/accent -> full theme object).
  mkFirefoxSources =
    originalSources: flavors:
    let
      upstream = lib.importJSON "${originalSources.firefox}/themes.json";

      merged = lib.mapAttrs (
        flavor: accents:
        let
          cfg = flavors.${flavor} or null;
        in
        if cfg == null then
          accents
        else
          lib.mapAttrs (
            accentName: upstreamTheme:
            if builtins.elem accentName cfg.accents then
              builtins.fromJSON (mkThemeJson {
                title = "Catppuccin ${flavor} ${accentName}";
                paletteHex = cfg.paletteHex;
                accent = cfg.accent or "mauve";
                slotOverrides = cfg.slotOverrides or { };
              })
            else
              upstreamTheme
          ) accents
      ) upstream;

      themesJson = pkgs.writeText "themes.json" (builtins.toJSON merged);

      patchedFirefox = pkgs.runCommand "catppuccin-firefox-themes" { } ''
        mkdir -p $out
        cp ${themesJson} $out/themes.json
      '';
    in
    if originalSources ? overrideScope then
      originalSources.overrideScope (
        _final: prev: {
          firefox = patchedFirefox;
        }
      )
    else
      originalSources
      // {
        firefox = patchedFirefox;
      };
in
{
  inherit
    mkThemeJson
    mkFirefoxSources
    ;
}
