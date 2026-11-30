{ lib, pkgs, ... }:
let
  # MARK: pinned version
  version = 19;
  nextVersion = version + 1;
in
{
  warnings = lib.optionals (pkgs ? "postgresql_${toString nextVersion}") [
    "PostgreSQL ${toString nextVersion} is available; consider upgrading from PostgreSQL ${toString version}."
  ];

  services.postgresql = {
    enable = true;
    package = pkgs.${"postgresql_${toString version}"};
  };
}
