{
  config,
  pkgs,
  ...
}:
let
  uid = toString config.users.users.sam.uid;
in
{
  systemd.packages = [
    (pkgs.writeTextDir "etc/systemd/system/user@${uid}.service.d/increase-evilness.conf" ''
      [Service]
      LimitNICE=-20
      LimitRTTIME = 200000
    '')
  ];

  security.pam.loginLimits = [
    {
      domain = "sam";
      item = "rtprio";
      type = "-";
      value = 20;
    }
  ];
}
