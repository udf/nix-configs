{
  lib,
  pkgs,
  customUtils,
  ...
}:
let
  inherit (customUtils) listFilesWithExt;
  pythonBin = lib.getExe (
    with pkgs;
    python3.withPackages (ps: [
      ps.python-mpd2
      (ps.buildPythonPackage {
        pname = "mpd-client-helper";
        version = "0.1";
        src = ./.;
        format = "other";
        dontCheckPythonMetadata = true;
        propagatedBuildInputs = [ ps.python-mpd2 ];
        installPhase = ''
          mkdir -p "$out/${python3.sitePackages}"
          cp "$src/_mpd.py" "$out/${python3.sitePackages}/_mpd.py"
        '';
      })
    ])
  );
  scriptFiles = (
    builtins.filter (file: !lib.hasPrefix "_" file) (listFilesWithExt {
      dir = ./.;
      relative = true;
      ext = ".py";
    })
  );
in
{
  custom.devShell.pythonPackageFns = [ (ps: [ ps.python-mpd2 ]) ];

  namedPackages = lib.listToAttrs (
    map (file: ({
      name = lib.removeSuffix ".py" (toString file);
      value = pkgs.writeScriptBin (toString file) ''
        #!${pythonBin}
        ${builtins.readFile (./. + "/${file}")}
      '';
    })) scriptFiles
  );
}
