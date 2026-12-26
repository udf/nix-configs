{ ... }:
{
  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_rusty";
      default_mode = "Auto";
      scheds.scx_rusty = {
        auto_mode = [
          "--perf"
          "1024"
          "--load-half-life"
          "0.5"
        ];
        gaming_mode = [
          "--perf"
          "1024"
          "--greedy-threshold"
          "2"
        ];
      };
    };
  };
}
