{ lib, ... }:
{
  programs.mpv.config = {
    "hwdec" = lib.mkForce "vaapi";
    "gpu-hwdec-interop" = lib.mkForce "vaapi";
  };
}
