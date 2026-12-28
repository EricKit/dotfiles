# procps provides watch. Zsh aliases fdfind and batcat to fd and bat.
packages=("${common_packages[@]}" zsh curl ca-certificates less fd-find procps)
install_packages() {
  if (( dry_run )); then echo "• Update APT indexes and install packages"; return 0; fi
  if ! command -v apt-get >/dev/null 2>&1; then
    echo "This installer requires apt-get on $distro." >&2
    return 1
  fi
  local apt_command=(apt-get)
  if (( non_interactive )); then
    apt_command=(env DEBIAN_FRONTEND=noninteractive apt-get)
    if (( EUID != 0 )); then apt_command=(sudo -n "${apt_command[@]}"); fi
  elif (( EUID != 0 )); then
    apt_command=(sudo apt-get)
  fi
  "${apt_command[@]}" update
  "${apt_command[@]}" install -y "${packages[@]}"
}
