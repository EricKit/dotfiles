# Bash 3.2 compatible. Paths on both sides are relative to their roots.
link_sources=(dots/home/{gitconfig,gitignore_global,vimrc,zshrc,dircolors})
link_targets=(.gitconfig.defaults .gitignore_global .vimrc .zshrc .dircolors)
if [[ $platform == Darwin ]]; then
  link_sources+=(dots/ghostty/config.ghostty)
  link_targets+=("Library/Application Support/com.mitchellh.ghostty/config.ghostty")
fi

check_links() {
  local file target parent
  if [[ ${HOME:-} != /* || $HOME == / || ! -d "$HOME" ]]; then
    echo "Expected HOME to be an existing absolute home directory." >&2
    return 1
  fi
  for file in "${link_sources[@]}" dots/home/zsh/prompt.zsh; do
    if [[ ! -f "$DOTFILES/$file" || ! -r "$DOTFILES/$file" ]]; then
      echo "Missing or unreadable source: $DOTFILES/$file" >&2
      return 1
    fi
  done
  for file in "${link_targets[@]}"; do
    target="$HOME/$file"
    if [[ ! -L "$target" && -e "$target" && ! -f "$target" ]]; then
      echo "Refusing to replace directory or special file: $target" >&2
      return 1
    fi
    parent=${target%/*}
    while [[ ! -e "$parent" && ! -L "$parent" ]]; do
      parent=${parent%/*}
    done
    if [[ ! -d "$parent" || ! -w "$parent" ]]; then
      echo "Cannot create links under $parent" >&2
      return 1
    fi
  done
  if [[ -L "$HOME/.dotfiles-backup" || ( -e "$HOME/.dotfiles-backup" && ! -d "$HOME/.dotfiles-backup" ) ]]; then
    echo "Expected a backup directory at $HOME/.dotfiles-backup" >&2
    return 1
  fi
}

# Run in a subshell so the recovery trap only covers the link step.
install_links() (
  set -e
  local i file src target backup_dir='' git_temp='' count=0
  local -a changed

  ensure_backup() {
    if [[ -z "$backup_dir" ]]; then
      mkdir -p -m 700 "$HOME/.dotfiles-backup"
      backup_dir=$(mktemp -d "$HOME/.dotfiles-backup/$(date +%Y-%m-%d_%H%M%S).XXXXXXXX")
      echo "• Backups: $backup_dir"
    fi
  }

  rollback_links() {
    if [[ -n $git_temp ]]; then unlink "$git_temp" || true; fi
    local j index dest
    echo "Linking failed. Attempting to restore previous configuration." >&2
    for ((j=count-1; j>=0; j--)); do
      index=${changed[j]}
      file=${link_targets[index]}
      dest="$HOME/$file"
      if [[ -L "$dest" && "$(readlink "$dest")" == "$DOTFILES/${link_sources[index]}" ]]; then
        if ! unlink "$dest"; then
          echo "Check $dest and restore its backup if present." >&2
          continue
        fi
      fi
      if [[ -n "$backup_dir" && ( -e "$backup_dir/$file" || -L "$backup_dir/$file" ) ]]; then
        if [[ -e "$dest" || -L "$dest" ]] || ! mv "$backup_dir/$file" "$dest"; then
          echo "Restore manually from $backup_dir/$file" >&2
        fi
      fi
    done
  }

  trap 'rollback_links' EXIT
  for i in "${!link_targets[@]}"; do
    file=${link_targets[i]}
    src="$DOTFILES/${link_sources[i]}"
    target="$HOME/$file"
    if [[ -L "$target" && "$target" -ef "$src" ]]; then
      echo "• Already linked: $file"
      continue
    fi
    if (( dry_run )); then
      if [[ -e "$target" || -L "$target" ]]; then
        echo "• Back up $target under $HOME/.dotfiles-backup/"
      fi
      echo "• Link $target -> $src"
      continue
    fi
    mkdir -p "${target%/*}"
    changed[count]=$i
    count=$((count + 1))
    if [[ -e "$target" || -L "$target" ]]; then
      ensure_backup
      if [[ $file == */* ]]; then mkdir -p "$backup_dir/${file%/*}"; fi
      mv "$target" "$backup_dir/$file"
    fi
    ln -s "$src" "$target"
    echo "• Linked: $file"
  done
  # Verify the entire set while recovery is still active.
  if (( ! dry_run )); then
    for i in "${!link_targets[@]}"; do
      target="$HOME/${link_targets[i]}"
      if [[ ! -L "$target" || ! "$target" -ef "$DOTFILES/${link_sources[i]}" ]]; then
        echo "Link verification failed: $target" >&2
        exit 1
      fi
    done
  fi
  install_git_config
  trap - EXIT
)
