{ pkgs, ... }:
{
  imports = [
    ../modules/uniborg.nix
  ];

  services.uniborg = {
    enable = true;
    users = {
      sam = {
        enable = true;
        extraPythonPackages =
          ps: with ps; [
            pillow
            ffmpeg-python
            numpy
            aiohttp
            mutagen
            hachoir
          ];
        python = pkgs.python3;
      };
    };
  };
}
