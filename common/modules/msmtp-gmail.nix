{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.custom.msmtp-gmail;
in
{
  options.custom.msmtp-gmail = {
    enable = mkEnableOption "Enable msmtp using gmail";

    sopsFile = mkOption {
      type = types.path;
      description = "Path to the sops-encrypted gmail app password file";
    };
  };

  config = mkIf cfg.enable {
    sops.secrets."gmail-pw" = {
      format = "binary";
      sopsFile = cfg.sopsFile;
    };

    environment.etc."aliases" = {
      text = ''
        root: tabhooked@gmail.com
      '';
      mode = "0644";
    };

    programs.msmtp = {
      enable = true;
      setSendmail = true;
      defaults.aliases = "/etc/aliases";
      accounts = {
        default = {
          host = "smtp.gmail.com";
          tls = true;
          auth = true;
          port = 587;
          user = "swiftyswindler";
          from = "swiftyswindler@gmail.com";
          passwordeval = "${pkgs.coreutils}/bin/cat ${config.sops.secrets."gmail-pw".path}";
        };
      };
    };

    systemd.services.sendmail.restartTriggers = [ config.sops.secrets."gmail-pw".path ];
  };
}
