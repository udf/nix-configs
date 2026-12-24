{ pkgs, ... }:
let
  inherit (pkgs.lib) getExe;
in
{
  nixpkgs.config.allowUnfree = true;

  virtualisation.vmware.host.enable = true;

  # Remove when #604063 is merged: https://github.com/NixOS/nixpkgs/pull/604063
  #
  # linuxKernel.packages is the overlay point: zfs.nix selects from it, and
  # linuxPackages/linuxPackagesFor never see top-level overlays.
  nixpkgs.overlays = [
    (final: prev: {
      linuxKernel = prev.linuxKernel // {
        packages = builtins.mapAttrs (
          _name: kernelPackages:
          kernelPackages.extend (
            _lprev: lfinal: {
              vmware = lfinal.vmware.overrideAttrs (old: {
                nativeBuildInputs = old.nativeBuildInputs ++ [ final.kmodigest ];

                postInstall = ''
                  find "$out/lib/modules/${kernelPackages.kernel.modDirVersion}" -type f -name '*.ko' -print0 |
                    while IFS= read -r -d "" module; do
                      ${getExe final.kmodigest} "$module"
                      xz "$module"
                    done
                '';
              });
            }
          )
        ) prev.linuxKernel.packages;
      };
    })
  ];
}
