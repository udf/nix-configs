{
  pkgs,
  ...
}:
{
  custom.pinnedVersions = {
    containers = {
      diun = "crazymax/diun:4.31";
      pihole = "docker.io/pihole/pihole:2026.11.0";
      nebula-sync = "ghcr.io/lovelaze/nebula-sync:v0.11.3";
      nextcloud-aio-imaginary = "nextcloud/aio-imaginary:20260527_140826";
      suwayomi-tachidesk = "ghcr.io/suwayomi/tachidesk:v2.3.2359";
      szuru-postgres = "postgres:16-alpine";
      frigate = "ghcr.io/blakeblackshear/frigate:0.18.3";
    };
    programs = {
      nicotine-plus = "3.3.11";
      flexget-webui = "2.0.29";
    };
    packages = {
      nextcloud = pkgs.nextcloud35;
    };
  };
}
