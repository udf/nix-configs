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
        name = "Downloads";
      }
      {
        path = "/syncthing";
        name = "syncthing";
      }
    ];

    kdeMerge.enable = true;
  };
}
