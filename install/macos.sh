find_homebrew() {
  local candidate
  for candidate in "$(type -P brew || true)" /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -f "$candidate" && -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

packages=("${common_packages[@]}" coreutils fd watch)
install_packages() {
  local brew_bin brew_installer brew_env
  if ! brew_bin=$(find_homebrew); then
    if (( dry_run )); then echo "• Install Homebrew"; return 0; fi
    echo "• Installing Homebrew…"
    brew_installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
    /bin/bash -c "$brew_installer"
    brew_bin=$(find_homebrew) || { echo "Homebrew installation not found." >&2; exit 1; }
  fi
  if (( dry_run )); then return 0; fi
  brew_env=$("$brew_bin" shellenv bash)
  eval "$brew_env"
  # Keep macOS Zsh and curl. Use Homebrew Vim and GNU file utilities.
  "$brew_bin" install "${packages[@]}"
}
