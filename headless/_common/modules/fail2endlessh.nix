{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.custom.fail2endlessh;

  # Backport of upstream cab1913805896e1176a8a6768180c24e7a697278 (gh-4238):
  # https://github.com/fail2ban/fail2ban/commit/cab1913805896e1176a8a6768180c24e7a697278
  # with backend = systemd, fail2ban globs journal files once at start and
  # hands them to python-systemd's Reader. Empty or rotated-away journal files
  # make the reader die with OSError(61, 'No data available'); afterwards every
  # main-cycle tick raises AttributeError("'NoneType' object has no attribute
  # 'wait'") until the jail goes idle (journald rotation races on this box).
  # The patch makes _globJournalFiles skip empty files and guards _journalAlive
  # against a None journal. Remove once fail2ban > 1.1.1 lands in nixpkgs.
  assertFail2banVersion =
    version:
    assert lib.assertMsg (
      version == "1.1.1"
    ) "fail2ban is newer than 1.1.1 in nixpkgs, check if this patch is still relevant";
    version;

  fail2banPkg = pkgs.fail2ban.overridePythonAttrs (old: {
    version = assertFail2banVersion old.version;
    patches = (old.patches or [ ]) ++ [
      ../patches/fail2ban-gh-4238-ignore-empty-journals.patch
    ];
  });
in
{
  options.custom.fail2endlessh = {
    enable = mkEnableOption "Enable fail2ban with endlessh jail";
    sshdPort = mkOption {
      description = "sshd port";
      type = types.port;
      default = 69;
    };
    endlesshPort = mkOption {
      description = "endlessh port";
      type = types.port;
      default = 22;
    };
  };

  config = mkIf cfg.enable {
    services.openssh = {
      ports = [ cfg.sshdPort ];
    };

    services.endlessh = {
      enable = true;
      port = cfg.endlesshPort;
      extraOptions = [ "-d 360000" ];
      openFirewall = true;
    };

    services.fail2ban = {
      enable = true;
      package = fail2banPkg;
      bantime-increment.enable = true;
      daemonSettings = {
        Definition = {
          dbpurgeage = "99y";
          loglevel = "DEBUG";
        };
      };
      jails.sshd.settings = {
        enabled = true;
        backend = "systemd";
        filter = "sshd[mode=aggressive]";
        action = "endlessh";
      };
    };

    systemd.services.fail2ban.after = [ "systemd-journal-flush.service" ];

    environment.etc."fail2ban/action.d/endlessh.conf".source =
      let
        dport = toString cfg.sshdPort;
        to-port = toString cfg.endlesshPort;
      in
      pkgs.writeText "endlessh.conf" ''
        [INCLUDES]
        before = iptables.conf

        [Definition]
        actionstart = <iptables> -t nat -N f2b-<name>
                      <iptables> -t nat -A f2b-<name> -j <returntype>
                      <iptables> -t nat -I PREROUTING -p tcp --dport ${dport} -j f2b-<name>

        actionstop = <iptables> -t nat -D PREROUTING -p tcp --dport ${dport} -j f2b-<name>
                     <actionflush>
                     <iptables> -t nat -X f2b-<name>

        actioncheck = <iptables> -t nat -n -L PREROUTING | grep -q 'f2b-<name>[ \t]'

        actionban = <iptables> -t nat -I f2b-<name> 1 -p tcp -s <ip> -j REDIRECT --dport ${dport} --to-port ${to-port}

        actionunban = <iptables> -t nat -D f2b-<name> -p tcp -s <ip> -j REDIRECT --dport ${dport} --to-port ${to-port}

        actionflush = <iptables> -t nat -F f2b-<name>

        [Init]
        blocktype = blackhole
      '';
  };
}
