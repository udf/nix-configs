{ ... }: {
  hardware.sensor.iio.enable = true;

  services.iio-niri = {
    enable = true;
    extraArgs = [
      "--transform"
      "normal"
      "keep"
      "180"
      "keep"
      "--monitor"
      "eDP-1"
    ];
  };
}
