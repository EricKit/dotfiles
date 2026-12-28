#!/usr/bin/env bash
# Compatible with macOS Bash 3.2. Zsh is installed before it is needed.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./install.sh [--dry-run] [--config-only] [--non-interactive]
  --dry-run          Preview changes without writing files or accessing the network.
  --config-only      Only back up and link dotfiles. No packages, plugins or prompts.
  --non-interactive  Skip prompts and login shell changes. Preserve existing identity.
  -h, --help         Show this help.
EOF
}

dry_run=0
config_only=0
non_interactive=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=1 ;;
    --config-only) config_only=1 ;;
    --non-interactive) non_interactive=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

install_dir="$(dirname "${BASH_SOURCE[0]}")/install"
source "$install_dir/report.sh"
source "$install_dir/validate.sh"
DOTFILES="${DOTFILES:-$HOME/.dotfiles}"

# ---------------- OS detect ----------------
platform=$(uname -s)
case "$platform" in
  Darwin) ;;
  Linux)
    distro=$( . /etc/os-release && printf '%s' "${ID:-}" ) || {
      echo "Cannot identify Linux distribution from /etc/os-release." >&2
      exit 1
    }
    case "$distro" in
      ubuntu|debian) ;;
      *) echo "Unsupported Linux distribution: $distro (expected Ubuntu or Debian)." >&2; exit 1 ;;
    esac
    ;;
  *) echo "Unsupported OS: $platform" >&2; exit 1 ;;
esac

DOTFILES=$(cd "$DOTFILES" && pwd -P)
source "$install_dir/links.sh"
source "$install_dir/git.sh"
check_git_files
check_links
validate_config
plugins=(zsh-syntax-highlighting zsh-autosuggestions)
zsh_data="${XDG_DATA_HOME:-$HOME/.local/share}/zsh"
if (( ! config_only )); then check_plugins; fi

link_configuration() {
  step=4
  check_links
  local i target unchanged=0 changed=0
  for i in "${!link_targets[@]}"; do
    target="$HOME/${link_targets[i]}"
    if [[ -L "$target" && "$target" -ef "$DOTFILES/${link_sources[i]}" ]]; then
      unchanged=$((unchanged + 1))
    else
      changed=$((changed + 1))
    fi
  done
  local git_action="Git config unchanged"
  if ! git_config_current; then
    if (( dry_run )); then git_action="would create local Git config"
    else git_action="local Git config written"; fi
  fi
  install_links
  if (( dry_run )); then
    results[step]="$changed planned, $unchanged unchanged, $git_action"
  else
    results[step]="$changed linked, $unchanged unchanged, $git_action"
  fi
}

if (( dry_run )); then echo "Dry run — no changes will be made."; fi
if (( config_only )); then
  echo "Configuration only — skipping packages, plugins, Git identity and login shell."
  results[0]=Passed
  link_configuration
  exit 0
fi

if (( non_interactive )); then
  exec </dev/null
  export NONINTERACTIVE=1 GIT_TERMINAL_PROMPT=0
elif (( ! dry_run )) && [[ ! -t 0 ]]; then
  echo "For unattended installation, use --non-interactive or --config-only." >&2
  exit 2
fi

results[0]=Passed
step=1
# ---------- Install packages ----------
common_packages=(git vim fzf ripgrep bat zoxide htop ncdu lnav)
if [[ $platform == Darwin ]]; then
  source "$install_dir/macos.sh"
else
  source "$install_dir/linux.sh"
fi
echo "• Packages for ${distro:-macOS}: ${packages[*]}"
install_packages

# Only the interactive installer offers to change the login shell.
if (( dry_run )); then
  results[1]="Planned (${#packages[@]} requested)"
else
  check_commands
  validate_config
  results[1]="Verified (${#packages[@]} requested)"
  if [[ $platform == Darwin && -x /bin/zsh ]]; then
    ZSH_PATH=/bin/zsh
  else
    ZSH_PATH=$(type -P zsh) || { echo "Zsh not found after package installation." >&2; exit 1; }
  fi
fi

step=2
results[2]="Skipped (unchanged)"
if (( non_interactive )) || [[ ${SHELL:-} == */zsh || ${SHELL:-} == zsh ]]; then
  echo "• Keep current login shell"
elif (( dry_run )); then
  results[2]="Would offer Zsh"
else
  read -r -p "Change login shell to $ZSH_PATH? [y/N] " answer
  if [[ $answer == [yY] || $answer == yes ]]; then
    if grep -Fxq "$ZSH_PATH" /etc/shells; then
      chsh -s "$ZSH_PATH"
      results[2]="Changed to $ZSH_PATH"
    else
      results[2]="Skipped ($ZSH_PATH is not in /etc/shells)"
    fi
  fi
fi

step=3
# Collect identity before replacing any dotfiles.
if [[ -e "$HOME/.gitconfig.user" || -L "$HOME/.gitconfig.user" ]]; then
  results[3]="Skipped (existing file)"
elif command -v git >/dev/null 2>&1 && git config --global --includes --get user.name >/dev/null &&
     git config --global --includes --get user.email >/dev/null; then
  results[3]="Skipped (existing global identity)"
elif (( non_interactive )); then
  results[3]="Skipped (unattended)"
  echo "• No Git identity configured. Set up ~/.gitconfig.user before committing."
elif (( dry_run )); then
  results[3]="Would prompt for name and email"
else
  read -r -p "Enter your full name: " GIT_NAME
  read -r -p "Enter your email address: " GIT_EMAIL
  if [[ -z ${GIT_NAME//[[:space:]]/} || -z ${GIT_EMAIL//[[:space:]]/} ]]; then
    echo "Git name and email cannot be blank." >&2
    exit 1
  fi
  git config --file "$HOME/.gitconfig.user" user.name "$GIT_NAME"
  git config --file "$HOME/.gitconfig.user" user.email "$GIT_EMAIL"
  results[3]="Created ~/.gitconfig.user"
fi

link_configuration

# ---------- Standalone Zsh plugins ----------
for i in "${!plugins[@]}"; do
  step=$((5 + i))
  name=${plugins[i]}
  dest="$zsh_data/$name"
  if [[ -d "$dest/.git" ]]; then
    action=update
  else
    action=clone
  fi
  echo "• $action $dest"
  if (( dry_run )); then
    results[step]="Would $action"
    continue
  fi
  if [[ $action == update ]]; then
    check_plugin_origin "$name" "$dest"
    git -C "$dest" pull --ff-only origin
    results[step]="Updated"
  else
    mkdir -p "$zsh_data"
    git clone --depth=1 "https://github.com/zsh-users/$name.git" "$dest"
    results[step]="Installed"
  fi
  if [[ ! -r "$dest/$name.zsh" ]]; then
    echo "Missing plugin entry point: $dest/$name.zsh" >&2
    exit 1
  fi
done
