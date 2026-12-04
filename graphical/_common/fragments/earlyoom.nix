{ ... }: {
  services.earlyoom = {
    enable = true;

    freeMemThreshold = 10;
    freeSwapThreshold = 5;

    extraArgs = [
      "--avoid"
      "^(niri|waybar|systemd|dbus-daemon|pipewire|wireplumber)$"
      "--prefer"
      "^(firefox|chromium|chrome)$"
    ];
  };

  systemd.oomd.enable = false;
}
