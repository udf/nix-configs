{
  config,
  pkgs,
  lib,
  ...
}:
{
  assertions = [
    {
      assertion = config.boot.kernelPackages.nvidiaPackages.latest.version == "620.73.04";
      message = "NVIDIA 'latest' driver is now ${config.boot.kernelPackages.nvidiaPackages.latest.version}! Jensen: It is safe to upgrade now.";
    }
  ];

  services.xserver.videoDrivers = [ "nvidia" ];

  boot = {
    kernelParams = [
      "nvidia-drm.fbdev=0"
      "nvidia.NVreg_DynamicPowerManagement=0x02"
    ];
  };

  hardware.nvidia = {
    modesetting.enable = true;

    powerManagement = {
      enable = true;
      finegrained = true;
    };

    open = true;
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
      version = "620.85.02";
      sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
      sha256_aarch64 = "sha256-h30YwEDEoCJG7wpY3zQ9xgajWTrbn8NCvEnm/Tb4vfI=";
      openSha256 = "sha256-pMAfJikevW482raBJdRBfqMwP9tJemA2znTVJRumPCo=";
      settingsSha256 = "sha256-FNI2CPrH4Bwde4lHH4jiR8veuZLkz9mzJqnYfRRkMws=";
      persistencedSha256 = "sha256-VpnStvOPKS7teaUY3enObBuDSaS4F1p71ZyXBV8T8as=";
    };

    prime = {
      amdgpuBusId = "PCI:8:0:0";
      nvidiaBusId = "PCI:1:0:0";
      offload = {
        enable = true;
        enableOffloadCmd = true;
        offloadCmdMainProgram = "nvidia-offload-old";
      };
    };
  };

  # Use AMD GPU by default
  environment.sessionVariables = {
    VK_DRIVER_FILES = "/run/opengl-driver/share/vulkan/icd.d/radeon_icd.x86_64.json";
  };

  environment.systemPackages = [
    (pkgs.writeShellScriptBin "nvidia-offload" ''
      unset VK_DRIVER_FILES
      exec nvidia-offload-old "$@"
    '')
  ];

}
