{ lib, pkgs, ... }:
let
  # MARK: pinned vesrion
  z-async = pkgs.fetchFromGitHub {
    owner = "marlonrichert";
    repo = "z-async";
    rev = "dcdc53e2ab1764633248633725b4e2c0a57c26c1";
    hash = "sha256-KAHXnN6jC5EGLUHjnsT+XMBvdLXYnAwYWHUMHNiBN34=";
  };
in
''
  fpath+=( ${z-async} )
  autoload -Uz zasync

  setopt PROMPT_SUBST
  _GITPROMPT_OUT=""

  _gitprompt_worker() {
    ${lib.getExe pkgs.gitprompt-rs} zsh
  }

  _gitprompt_cb() {
    _GITPROMPT_OUT="$(zasync reply gitprompt)"
    zle reset-prompt
  }
  zle -N _gitprompt_cb

  _gitprompt_precmd() {
    _GITPROMPT_OUT='%F{8}(...)%f'
    zasync start gitprompt _gitprompt_worker _gitprompt_cb
  }

  autoload -Uz add-zsh-hook
  add-zsh-hook precmd _gitprompt_precmd

  export RPROMPT='$_GITPROMPT_OUT'
''
