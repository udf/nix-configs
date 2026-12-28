{ ... }:
{
  boot.kernelModules = [ "drivetemp" ];
  programs.coolercontrol.enable = true;
}
