{ ... }: {
  programs.git = {
    enable = true;

    settings = {
      user = {
        name = "udf";
        email = "tabhooked@gmail.com";
      };
      alias = {
        c = "commit";
        d = "diff";
        ds = "diff --stat";
      };
      init.defaultBranch = "master";
      push.autoSetupRemote = true;
      pull.rebase = true;
      submodule.recurse = true;
      diff.sopsdiffer.textconv = "sops decrypt";
    };
  };
}
