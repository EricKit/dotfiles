# Keep repository and environment names literal in the prompt.
unsetopt prompt_subst prompt_bang
export VIRTUAL_ENV_DISABLE_PROMPT=1

autoload -Uz add-zsh-hook vcs_info
zmodload zsh/datetime
zmodload zsh/langinfo
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:git:*' check-for-changes true
# Put staged/unstaged flags before the separator so both produce one star.
zstyle ':vcs_info:git:*' formats '%c%u:%b'
zstyle ':vcs_info:git:*' actionformats '%c%u:%b|%a'

prompt_preexec() {
  typeset -g prompt_started=$EPOCHREALTIME
}

prompt_precmd() {
  local last_exit=$?
  local -i elapsed=0
  if [[ -n $prompt_started ]]; then
    elapsed=$(( EPOCHREALTIME - prompt_started ))
    unset prompt_started
  fi

  # SSH may only forward TERM=xterm-256color. The client renders the icons.
  local git_icon='' ssh_icon='' python_icon='' time_icon=''
  if [[ ${PROMPT_GLYPHS:-1} == 1 && $TERM != dumb && $langinfo[CODESET] == UTF-8 ]]; then
    git_icon=' '
    python_icon=' '
    time_icon=' '
    [[ -n $SSH_CONNECTION || -n $SSH_TTY ]] && ssh_icon=' '
  fi

  PROMPT=''
  if (( EUID == 0 )); then
    PROMPT="%F{red}${ssh_icon}%n@%m%f "
  elif [[ -n $SSH_CONNECTION || -n $SSH_TTY ]]; then
    PROMPT="%F{yellow}${ssh_icon}%n@%m%f "
  fi
  PROMPT+='%F{blue}%3~%f'

  local -x GIT_NO_LAZY_FETCH=1
  vcs_info
  if [[ -n $vcs_info_msg_0_ ]]; then
    local branch=${vcs_info_msg_0_#*:}
    if [[ $vcs_info_msg_0_ == :* ]]; then
      PROMPT+=" %F{green}(${git_icon}$branch)%f"
    else
      PROMPT+=" %F{yellow}(${git_icon}$branch*)%f"
    fi
  fi
  if (( last_exit || EUID == 0 )); then
    PROMPT+=' %F{red}%(!.#.❯)%f '
  else
    PROMPT+=' %F{green}❯%f '
  fi

  RPROMPT=''
  if [[ -n $VIRTUAL_ENV ]]; then
    local venv=${VIRTUAL_ENV:t}
    RPROMPT+="%F{cyan}(${python_icon}${venv//\%/%%})%f "
  fi
  [[ -n ${jobstates[*]} ]] && RPROMPT+='%j job%(2j.s.) '
  (( elapsed >= 3 )) && RPROMPT+="%F{8}${time_icon}${elapsed}s%f "
  (( last_exit )) && RPROMPT+="%F{red}✗ $last_exit%f"
  RPROMPT=${RPROMPT% }
}

add-zsh-hook preexec prompt_preexec
add-zsh-hook precmd prompt_precmd
