{
  config,
  lib,
  pkgs,
  ...
}:
let
  nvmeSchedule = "-s (S/../../1/00|L/../15/./06)";
in
{
  environment.systemPackages = with pkgs; [
    smartmontools
    (pkgs.symlinkJoin {
      name = "gsmartcontrol-wayland";
      paths = [ pkgs.gsmartcontrol ];
      postBuild = ''
        # fix env when running under pkexec
        rm $out/bin/gsmartcontrol-root
        cat << 'EOF' > $out/bin/gsmartcontrol-root
        #!${pkgs.runtimeShell}
        exec /run/wrappers/bin/pkexec env \
          WAYLAND_DISPLAY="$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" \
          XDG_RUNTIME_DIR=/run/user/0 \
          ${pkgs.gsmartcontrol}/bin/gsmartcontrol "$@"
        EOF
        chmod +x $out/bin/gsmartcontrol-root
      '';
    })
  ];

  services.smartd = {
    enable = true;
    autodetect = false;
    notifications = {
      # test = true;
      mail = {
        enable = true;
        sender = "smartd on ${config.networking.hostName}";
      };
    };
    devices = [
      # root
      {
        device = "/dev/disk/by-id/nvme-MKNSSDTS2TB-D8_MK24092915D8B766C";
        options = lib.concatStringsSep " " [
          "-a"
          nvmeSchedule
          "-W 0,0,75"
        ];
      }
      # arch
      {
        device = "/dev/disk/by-id/nvme-MKNSSDPE2TB-D8_MK210507103B7F354";
        options = lib.concatStringsSep " " [
          "-a"
          nvmeSchedule
          "-W 0,0,75"
        ];
      }
    ];
  };

  custom.msmtp-gmail = {
    enable = true;
    sopsFile = "${config.custom.sops.secretDir}/gmail-pw";
  };
}
