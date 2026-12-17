{
  config,
  lib,
  pkgs,
  ...
}:
let
  secretsDir = config.custom.sops.secretDir;
  states = [
    "ONLINE"
    "ONBATT"
    "LOWBATT"
    "FSD"
    "COMMOK"
    "COMMBAD"
    "SHUTDOWN"
    "REPLBATT"
    "NOCOMM"
    "NOPARENT"
  ];
in
{
  sops.secrets."upsd-password" = {
    format = "binary";
    sopsFile = "${secretsDir}/upsd-password";
    restartUnits = [
      "upsd.service"
      "upsmon.service"
    ];
  };

  services.udev.extraRules =
    let
      systemctl = "${lib.getExe' pkgs.systemd "systemctl"}";
      services = "upsd.service upsmon.service";
    in
    ''
      SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_interface", ENV{PRODUCT}=="665/5161/*", ACTION=="add", RUN+="${systemctl} start ${services}"
      SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_interface", ENV{PRODUCT}=="665/5161/*", ACTION=="remove", RUN+="${systemctl} stop ${services}"
    '';

  systemd.services.clear-upsd-pids = {
    wantedBy = [
      "upsd.service"
      "upsmon.service"
    ];
    before = [
      "upsd.service"
      "upsmon.service"
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = "yes";
    };

    script = ''
      rm -f -v /var/lib/nut/*.pid
    '';
  };

  users.groups.nutmon = {
    gid = 69;
  };

  power.ups = {
    enable = true;
    mode = "netserver";

    ups.mecer-vesta-3k = {
      driver = "nutdrv_qx";
      port = "auto";
      directives = [
        "default.battery.voltage.low = 46.0"
        "default.battery.voltage.high = 54.5"
      ];
      shutdownOrder = -1;
    };

    upsd.listen = [
      {
        address = "127.0.0.1";
        port = 3493;
      }
      {
        address = "192.168.0.3";
        port = 3493;
      }
    ];

    users.sam = {
      passwordFile = config.sops.secrets."upsd-password".path;
      instcmds = [ "ALL" ];
      actions = [ "SET" ];
    };

    upsmon = {
      monitor."mecer-vesta-3k@localhost" = {
        user = "sam";
        passwordFile = config.sops.secrets."upsd-password".path;
      };
      settings = {
        MINSUPPLIES = 1;
        NOTIFYCMD = "/etc/nut/notify.sh";
        POLLFREQ = 1;
        POLLFREQALERT = 1;
        NOTIFYMSG = map (status: [
          status
          "\"%s\""
        ]) states;
        NOTIFYFLAG = map (status: [
          status
          "EXEC"
        ]) states;
        SHUTDOWNCMD = "/bin/true";
      };
    };
  };

  environment.etc."nut/notify.sh".source = pkgs.writeScript "notify.sh" ''
    #!${pkgs.bash}/bin/bash
    echo $NOTIFYTYPE on $1 | ${pkgs.systemd}/bin/systemd-cat -p warning -t upsmon-notify
    pw="$(${pkgs.coreutils}/bin/cat ${config.sops.secrets."upsd-password".path})"
    if [ "$NOTIFYTYPE" == "ONBATT" ]; then
      sleep 5
      ${pkgs.nut}/bin/upscmd -u sam -p "$pw" $1 beeper.toggle
    fi
    if [ "$NOTIFYTYPE" == "LOWBATT" ]; then
      ${pkgs.nut}/bin/upscmd -u sam -p "$pw" $1 shutdown.return
    fi
  '';
}
