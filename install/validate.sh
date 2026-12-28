# Parse without sourcing interactive files or reading private Git includes.
validate_config() {
  if command -v zsh >/dev/null 2>&1; then
    zsh -fn "$DOTFILES/dots/home/zshrc"
    zsh -fn "$DOTFILES/dots/home/zsh/prompt.zsh"
  else
    echo "• Skipped Zsh syntax check (zsh unavailable)"
  fi
  if command -v git >/dev/null 2>&1; then
    git config --file "$DOTFILES/dots/home/gitconfig" --no-includes --list >/dev/null
  else
    echo "• Skipped Git syntax check (git unavailable)"
  fi
}

check_plugin_origin() {
  local name=$1 dest=$2 url
  url=$(git -C "$dest" remote get-url origin) || return 1
  case "${url%.git}" in
    "https://github.com/zsh-users/$name"|"git@github.com:zsh-users/$name"|"ssh://git@github.com/zsh-users/$name") ;;
    *) echo "Unexpected plugin origin for $dest. Check its Git remote before updating." >&2; return 1 ;;
  esac
}

check_plugins() {
  local name dest
  for name in "${plugins[@]}"; do
    dest="$zsh_data/$name"
    if [[ -d "$dest/.git" ]]; then
      check_plugin_origin "$name" "$dest"
    elif [[ -e "$dest" || -L "$dest" ]]; then
      echo "Plugin path already exists without a Git checkout: $dest" >&2
      return 1
    fi
  done
}

check_commands() {
  local cmd missing=''
  for cmd in git vim curl zsh fzf rg zoxide htop ncdu lnav watch less; do
    command -v "$cmd" >/dev/null 2>&1 || missing="$missing $cmd"
  done
  command -v bat >/dev/null 2>&1 || command -v batcat >/dev/null 2>&1 || missing="$missing bat"
  command -v fd >/dev/null 2>&1 || command -v fdfind >/dev/null 2>&1 || missing="$missing fd"
  if [[ -n $missing ]]; then
    echo "Commands missing from PATH after package installation:$missing" >&2
    return 1
  fi
}
