{ ... }:
{
  services.tlp = {
    enable = true;
    pd.enable = true;
    settings = {
      TLP_AUTO_SWITCH = 0;
      TLP_PROFILE_DEFAULT = "PRF";

      CPU_SCALING_GOVERNOR_ON_AC = "powersave";
      CPU_SCALING_GOVERNOR_ON_BAL = "powersave";
      CPU_SCALING_GOVERNOR_ON_SAV = "powersave";

      CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
      CPU_ENERGY_PERF_POLICY_ON_BAL = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_SAV = "power";

      CPU_SCALING_MIN_FREQ_ON_AC = 555531;
      CPU_SCALING_MIN_FREQ_ON_BAL = 555531;
      CPU_SCALING_MIN_FREQ_ON_SAV = 555531;

      RUNTIME_PM_ON_AC = "auto";
      RUNTIME_PM_ON_BAL = "auto";
      RUNTIME_PM_ON_SAV = "auto";

      SOUND_POWER_SAVE_ON_AC = 0;
      SOUND_POWER_SAVE_ON_BAL = 0;
      SOUND_POWER_SAVE_ON_SAV = 0;

      WOL_DISABLE = "N";
    };
  };
}
