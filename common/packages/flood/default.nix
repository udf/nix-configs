{ pkgs, ... }:
pkgs.flood.overrideAttrs (old: {
  patches = [ ./flood-more-sane-selection-colors.patch ];
})
