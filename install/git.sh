# Git writes through symlinks. Only the read-only defaults belong in the checkout.
git_config="$HOME/.gitconfig"
git_include='    path = ~/.gitconfig.defaults'
git_config_current() {
  [[ -f "$git_config" && ! -L "$git_config" && ! "$git_config" -ef "$DOTFILES/dots/home/gitconfig" ]] &&
    grep -Fxq "$git_include" "$git_config"
}

check_git_files() {
  local file
  for file in "$git_config" "$HOME/.gitconfig.user"; do
    if [[ -e "$file" || -L "$file" ]]; then
      if [[ ! -f "$file" || ! -r "$file" ]]; then
        echo "Expected a readable Git configuration file: $file" >&2
        return 1
      fi
      if command -v git >/dev/null 2>&1; then
        git config --file "$file" --no-includes --list >/dev/null
      fi
    fi
  done
}

# Called last inside install_links. The temporary file lives on the same
# filesystem as ~/.gitconfig, so the old config stays active until rename.
install_git_config() {
  if git_config_current; then
    echo "• Keep local ~/.gitconfig"
    return 0
  fi
  if (( dry_run )); then
    echo "• Create a writable ~/.gitconfig with shared defaults and preserve local settings"
    return 0
  fi
  git_temp=$(mktemp "$HOME/.gitconfig.XXXXXXXX")
  printf '[include]\n%s\n' "$git_include" > "$git_temp"
  if [[ -f "$git_config" ]]; then
    ensure_backup
    cp -pP "$git_config" "$backup_dir/.gitconfig"
    # Retire the old managed symlink without duplicating the shared defaults.
    if [[ ! "$git_config" -ef "$DOTFILES/dots/home/gitconfig" ]]; then
      cat "$git_config" >> "$git_temp"
    fi
  fi
  if command -v git >/dev/null 2>&1; then
    git config --file "$git_temp" --includes --list >/dev/null
  fi
  mv -f "$git_temp" "$git_config"
  git_temp=''
}
