# Keep the original exit code and report unfinished work even under set -e.
steps=("Preflight" "Packages" "Login shell" "Git identity" "Dotfiles" "Syntax highlighting" "Autosuggestions")
results=()
step=0
mode=standard
if (( non_interactive )); then mode=unattended; fi
if (( config_only )); then
  mode=configuration-only
  for i in 1 2 3 5 6; do results[i]="Skipped (configuration only)"; done
fi
if (( dry_run )); then mode="$mode preview"; fi

report_installation() {
  local code=$1 i
  if (( code != 0 )); then
    results[step]="FAILED (exit $code)"
    exec >&2
  fi
  printf '\nDotfiles — %s — %s\n' "${distro:-${platform:-unknown platform}}" "$mode"
  for i in "${!steps[@]}"; do
    printf '  %-21s %s\n' "${steps[i]}" "${results[i]:-Not run}"
  done
  if (( code != 0 )); then
    echo "Stopped at ${steps[step]}. Correct the error above and rerun the installer."
  elif (( dry_run )); then
    echo "Preview complete. No changes made."
  elif (( ! config_only )); then
    echo "Open a new terminal or run: exec zsh"
  fi
}
trap 'report_installation "$?"' EXIT
