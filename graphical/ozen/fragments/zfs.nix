{
  config,
  lib,
  pkgs,
  ...
}:
let
  # regular kernel releases go EOL before ZFS updates to support the newest one
  # this causes the kernel package to go backwards, so only pick from LTS kernels
  zfsCompatibleLTSKernelPackages = lib.filterAttrs (
    name: kernelPackages:
    (builtins.match "linux_[0-9]+_[0-9]+" name) != null
    && (builtins.tryEval kernelPackages).success
    && (kernelPackages.kernel.isLTS or false)
    && (!kernelPackages.${config.boot.zfs.package.kernelModuleAttribute}.meta.broken)
  ) pkgs.linuxKernel.packages;
  latestKernelPackage = lib.last (
    lib.sort (a: b: (lib.versionOlder a.kernel.version b.kernel.version)) (
      builtins.attrValues zfsCompatibleLTSKernelPackages
    )
  );
in
{
  boot = {
    kernelPackages = latestKernelPackage;
    kernelParams = [
      "zfs.zfs_arc_max=${toString (1024 * 1024 * 1024 * 8)}" # 8G
    ];
  };
}
