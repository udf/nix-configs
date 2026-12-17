{ ... }: {
  programs.git = {
    enable = true;
    settings = {
      user.signingkey = "E94E4702E3C6D729";
      commit.gpgSign = true;
      tag.gpgSign = true;
    };
  };
}
