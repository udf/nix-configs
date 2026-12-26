{ pkgs, ... }: {
  home.packages = with pkgs; [
    (cantata.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./show-progress-and-time-left.patch ];
    }))
  ];
}
