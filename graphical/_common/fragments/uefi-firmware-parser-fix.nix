{
  lib,
  ...
}:
{
  # Broke because of https://github.com/NixOS/nixpkgs/pull/586294
  # Fixed in PR: https://github.com/NixOS/nixpkgs/pull/607788
  nixpkgs.overlays = [
    (final: prev: {
      uefi-firmware-parser =
        (prev.uefi-firmware-parser.overrideAttrs (
          old:
          assert lib.assertMsg (!(old.dontCheckPythonMetadata or false))
            "uefi-firmware-parser upstream now sets dontCheckPythonMetadata; remove the uefi-firmware-parser-fix fragment";
          {
            dontCheckPythonMetadata = true;
          }
        )).overrideAttrs
          (old: {
            # keep the binary name from the pname override
            meta = (old.meta or { }) // { };
          });
    })
  ];
}
