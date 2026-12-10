{ ... }: {
  services.earlyoom = {
    enable = true;

    freeMemThreshold = 5;
    freeSwapThreshold = 10;

    extraArgs = [
      "--avoid"
      "^(niri|waybar|systemd|dbus-daemon|pipewire|wireplumber)$"
      "--prefer"
      "^(firefox|chromium|chrome)$"
    ];
  };

  systemd.oomd.enable = false;
}
