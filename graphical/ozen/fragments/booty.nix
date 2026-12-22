{ lib, ... }:
let
  hddSchedule = "-s (S/../../1/00|L/../15/./18)";
  ssdSchedule = "-s (S/../../1/00|L/../15/./06)";
in
{
  boot.zfs.extraPools = [ "booty" ];

  disko.zfs.settings.ignoredDatasets = [
    "booty"
    "booty/*"
  ];

  services.smartd.devices = [
    {
      device = "/dev/disk/by-id/ata-ST8000DM004-2CX188_WCT443M2";
      options = lib.concatStringsSep " " [
        "-a"
        "-n standby,15"
        hddSchedule
        "-W 0,0,45"
      ];
    }
    {
      device = "/dev/disk/by-id/ata-ST8000DM004-2U9188_WSC2RPAQ";
      options = lib.concatStringsSep " " [
        "-a"
        "-n standby,15"
        hddSchedule
        "-W 0,0,45"
      ];
    }
    {
      device = "/dev/disk/by-id/ata-ST8000DM004-2CX188_WCT2GMMS";
      options = lib.concatStringsSep " " [
        "-a"
        "-n standby,15"
        hddSchedule
        "-W 0,0,45"
      ];
    }
    {
      device = "/dev/disk/by-id/ata-ST8000DM004-2CX188_WCT45B31";
      options = lib.concatStringsSep " " [
        "-a"
        "-n standby,15"
        hddSchedule
        "-W 0,0,45"
      ];
    }
    {
      device = "/dev/disk/by-id/ata-ST8000DM004-2CX188_WCT4653S";
      options = lib.concatStringsSep " " [
        "-a"
        "-n standby,15"
        hddSchedule
        "-W 0,0,45"
      ];
    }
    {
      device = "/dev/disk/by-id/ata-ST8000DM004-2CX188_WCT339T9";
      options = lib.concatStringsSep " " [
        "-a"
        "-n standby,15"
        hddSchedule
        "-W 0,0,45"
      ];
    }
    {
      device = "/dev/disk/by-id/ata-CT1000MX500SSD1_2008E28C84E2";
      options = lib.concatStringsSep " " [
        "-a"
        ssdSchedule
        "-W 0,0,45"
      ];
    }
    {
      device = "/dev/disk/by-id/ata-KINGSTON_SA400S37960G_50026B7783E3EF82";
      options = lib.concatStringsSep " " [
        "-a"
        ssdSchedule
        "-W 0,0,40"
      ];
    }
  ];
}
