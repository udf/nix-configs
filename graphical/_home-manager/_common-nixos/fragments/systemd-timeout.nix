{
  # fix broken units hanging home-manager activation (default is 120s)
  systemd.user.servicesStartTimeoutMs = 30000;
}
