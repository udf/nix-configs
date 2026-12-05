{ pkgs, ... }:
{
  services.acpid.handlers = {
    tlp-reset = {
      event = "ac_adapter/*";
      action = ''
        (
          ${pkgs.coreutils}/bin/sleep 3
          ${pkgs.tlp}/bin/tlp start
        ) &
      '';
    };
  };

  services.tlp = {
    enable = true;
    pd.enable = true;
    settings = {
      TLP_AUTO_SWITCH = 1;
      TLP_PROFILE_AC = "PRF";
      TLP_PROFILE_BAT = "SAV";

      AMDGPU_ABM_LEVEL_ON_AC = 0;
      AMDGPU_ABM_LEVEL_ON_BAT = 0;
      AMDGPU_ABM_LEVEL_ON_SAV = 0;

      CPU_SCALING_GOVERNOR_ON_AC = "powersave";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";

      CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_SAV = "power";

      PLATFORM_PROFILE_ON_AC = "performance";
      PLATFORM_PROFILE_ON_BAT = "quiet";

      CPU_SCALING_MIN_FREQ_ON_AC = 423206;
      CPU_SCALING_MIN_FREQ_ON_BAT = 423206;
      CPU_SCALING_MIN_FREQ_ON_SAV = 423206;

      RUNTIME_PM_ON_AC = "auto";
      RUNTIME_PM_ON_BAT = "auto";
      RUNTIME_PM_DENYLIST = "01:00.0 01:00.1";

      SOUND_POWER_SAVE_ON_AC = 1;
      SOUND_POWER_SAVE_ON_BAT = 1;

      START_CHARGE_THRESH_BAT0 = 95;
      START_CHARGE_THRESH_BAT1 = 95;
      STOP_CHARGE_THRESH_BAT0 = 100;
      STOP_CHARGE_THRESH_BAT1 = 100;
    };
  };
}
