{ lib, pkgs, ... }:
let
  dirColorsConf = import ./dircolors.nix { inherit lib pkgs; };
  rightPromptConf = import ./right-prompt.nix { inherit lib pkgs; };
  zshCommandTimePkg = pkgs.zsh-command-time.overrideAttrs (
    old:
    assert old.version == "2020-11-15";
    {
      # MARK: pinned version
      version = "2026-02-23";
      src = pkgs.fetchFromGitHub {
        owner = "popstas";
        repo = "zsh-command-time";
        rev = "f163ac1d41f8645d1d055393e52692e2ee185e5f";
        hash = "sha256-6Dy5uCzLgBJZIepFvylPhsaK4URinAwbJW7XmSBGj7M=";
      };
    }
  );
in
''
  ${builtins.readFile ./zshrc}

  # dircolors (from ${dirColorsConf})
  ${builtins.readFile "${dirColorsConf}/dircolors-sh"}

  # right prompt
  export RPROMPT='$(${lib.getExe pkgs.gitprompt-rs} zsh)'
  ${rightPromptConf}

  # syntax highlighting plugin
  typeset -gA FAST_BLIST_PATTERNS
  FAST_BLIST_PATTERNS[/mnt/*]=1
  source "${pkgs.zsh-fast-syntax-highlighting}/share/zsh/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh"

  # zsh-edit
  source ${pkgs.zsh-edit}/share/zsh/zsh-edit/zsh-edit.plugin.zsh
  zstyle ':edit:*' word-chars '~*?'
  bindkey '^[^?' backward-kill-shell-word
  bindkey '^H'   backward-kill-subword
  bindkey '^W'   backward-kill-subword

  # zsh-command-time
  source ${zshCommandTimePkg}/share/zsh/plugins/command-time/command-time.plugin.zsh
  typeset -F SECONDS
  ZSH_COMMAND_TIME_COLOR="white"
  ZSH_COMMAND_TIME_MIN_SECONDS=3
  ZSH_COMMAND_TIME_ECHO=1

  # fzf + custom commands
  export FZF_DEFAULT_OPTS="--color=dark"
  function fzf() { ${pkgs.fzf}/bin/fzf "$@" }
  source "${pkgs.fzf}/share/fzf/key-bindings.zsh"
  source "${pkgs.fzf}/share/fzf/completion.zsh"

  ${builtins.readFile ./fzf-widgets.zsh}
''
