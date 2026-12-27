{ config, ... }:
{
  custom.file-places = {
    bookmarks = [
      {
        path = "/tmp";
        name = "tmp";
      }
      {
        path = "${config.home.homeDirectory}/mpv_screenshots";
        name = "mpv_screenshots";
      }
      {
        path = "${config.home.homeDirectory}/mpv_clips";
        name = "mpv_clips";
      }
      {
        path = "${config.home.homeDirectory}/Downloads";
        name = "home/Downloads";
      }
      {
        path = "/downloads";
        name = "soap/downloads";
      }
      {
        path = "/syncthing";
        name = "syncthing";
      }
      {
        path = "/vm-images";
        name = "vm-images";
      }
      {
        path = "/booty";
        name = "booty";
      }
      {
        path = "/booty/media";
        name = "booty/media";
      }
      {
        path = "/booty/music/music";
        name = "booty/music";
      }
      {
        path = "/booty/misc/backups";
        name = "booty/backups";
      }
      {
        path = "/booty/misc";
        name = "booty/misc";
      }
    ];

    kdeMerge.enable = true;
  };
}
