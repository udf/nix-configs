{
  config,
  pkgs,
  lib,
  ...
}:

let
  dependencies =
    with pkgs;
    lib.makeBinPath [
      sox
      xdg-utils
      dbus
    ];
  utils =
    with pkgs.python3Packages;
    buildPythonPackage {
      pname = "sox-spectrogram-utils";
      version = "0.1";
      src = ./.;
      format = "other";
      dontCheckPythonMetadata = true;
      installPhase = ''
        mkdir -p "$out/${pkgs.python3.sitePackages}"
        cp "$src/utils.py" "$out/${pkgs.python3.sitePackages}/utils.py"
      '';
    };
in
{
  custom.devShell.pythonPackageFns = [
    (
      ps: with ps; [
        aiostream
        rich
      ]
    )
  ];

  xdg.desktopEntries.sox-spectrogram = {
    name = "View Sox Spectrograms";
    exec = "${lib.getExe config.namedPackages.sox-spectrogram} \"--viewer=dbus-run-session ${lib.getExe config.namedPackages.gthumb}\" %F";
    terminal = true;
    mimeType = [
      "audio/*"
      "inode/directory"
    ];
  };

  namedPackages.sox-spectrogram = pkgs.writers.writePython3Bin "sox-spectrogram" {
    libraries = with pkgs.python3Packages; [
      aiostream
      rich
    ];
    flakeIgnore = [
      "E111"
      "E114"
      "E121"
      "E501"
      "E722"
    ];
    makeWrapperArgs = [
      "--prefix"
      "PATH"
      ":"
      dependencies
      "--prefix"
      "PYTHONPATH"
      ":"
      "${utils}/${pkgs.python3.sitePackages}"
    ];
  } (builtins.readFile ./sox-spectrogram.py);
  home.packages = with pkgs; [
    sox
  ];
}
