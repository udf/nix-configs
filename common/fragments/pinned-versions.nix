{
  pkgs,
  ...
}:
{
  custom.pinnedVersions = {
    containers = {
      diun = "docker.io/crazymax/diun:4.34";
      pihole = "docker.io/pihole/pihole:2026.11.0";
      nebula-sync = "ghcr.io/lovelaze/nebula-sync:v0.11.3";
      nextcloud-aio-imaginary = "docker.io/nextcloud/aio-imaginary:20261119_161514";
      suwayomi-tachidesk = "ghcr.io/suwayomi/tachidesk:v2.4.2512";
      szuru-postgres = "docker.io/postgres:16-alpine";
      frigate = "ghcr.io/blakeblackshear/frigate:0.18.4";
      radiance = "docker.io/stilldeadcode/radiance:2.12.1";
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
