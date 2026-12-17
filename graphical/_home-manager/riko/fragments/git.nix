{ ... }: {
  programs.git = {
    enable = true;
    settings = {
      user.signingkey = "5472D3B2EB25689E";
      commit.gpgSign = true;
      tag.gpgSign = true;
    };
  };
}
