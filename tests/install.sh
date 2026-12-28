#!/usr/bin/env bash
# Offline checks. Never run the package installer or use the real home directory.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" DOTFILES="$tmp/checkout with spaces" GIT_CONFIG_NOSYSTEM=1
unset GIT_CONFIG_GLOBAL GIT_DIR GIT_WORK_TREE GIT_CONFIG XDG_DATA_HOME XDG_CONFIG_HOME
mkdir "$HOME" "$DOTFILES"
cp -R "$root/dots" "$root/install" "$root/install.sh" "$DOTFILES/"
cd "$HOME"
install="$DOTFILES/install.sh"
defaults="$DOTFILES/dots/home/gitconfig"
cp "$defaults" "$tmp/original"
fail() { echo "Failed: $*" >&2; exit 1; }
expect_failure() {
  if "$@" > "$tmp/log" 2>&1; then fail "unexpected success: $*"; fi
  grep -q FAILED "$tmp/log" || fail "missing error report"
}

git config --global user.name 'Example User'
git config --global user.email 'user@example.org'
git config --global core.editor 'vi'
echo old > .vimrc
echo personal > .tmux.conf
"$install" --config-only --dry-run > "$tmp/log"
[[ ! -e .dotfiles-backup && ! -e .zshrc ]]
mkdir .dircolors
expect_failure "$install" --config-only
rmdir .dircolors
printf '[broken\n' > .gitconfig.user
expect_failure "$install" --config-only
printf '[test]\n  private = yes\n' > .gitconfig.user

# Force failure after a file has already been moved.
mkdir "$tmp/bin"
cat > "$tmp/bin/ln" <<'MOCK'
#!/bin/bash
if [[ $3 == "$HOME/.zshrc" ]]; then exit 23; fi
exec /bin/ln "$@"
MOCK
chmod +x "$tmp/bin/ln"
PATH="$tmp/bin:$PATH" expect_failure "$install" --config-only
[[ $(cat .vimrc) == old && ! -L .gitconfig.defaults ]]
"$install" --config-only > "$tmp/log"
[[ ! -L .gitconfig && .gitconfig.defaults -ef "$defaults" ]]
[[ $(git config user.email) == user@example.org && $(git config core.editor) == vi ]]
[[ $(git config test.private) == yes && $(cat .tmux.conf) == personal ]]
git config --global user.name 'Changed Name'
"$install" --config-only > "$tmp/log"
grep -q '0 linked' "$tmp/log"
[[ $(git config user.name) == 'Changed Name' ]]
cmp "$defaults" "$tmp/original"

# Exercise migration from the original symlink and a custom checkout path.
mkdir "$tmp/legacy"
export HOME="$tmp/legacy"
cd "$HOME"
ln -s "$defaults" .gitconfig
printf '[user]\n  email = legacy@example.org\n' > .gitconfig.user
"$install" --config-only > "$tmp/log"
[[ ! -L .gitconfig && $(git config user.email) == legacy@example.org ]]
git config --global user.email new@example.org
[[ $(git config user.email) == new@example.org ]]
cmp "$defaults" "$tmp/original"
if command -v zsh >/dev/null; then
  SSH_TTY=/dev/pts/test zsh -f -c '
    expected=$DOTFILES
    source ~/.zshrc
    [[ $DOTFILES -ef $expected && $+functions[prompt_precmd] == 1 && $+functions[code] == 0 ]]
  '
fi
# A checkout from another origin must fail preflight without fetching.
plugin="$HOME/.local/share/zsh/zsh-autosuggestions"
git init -q "$plugin"
git -C "$plugin" remote add origin https://example.org/other.git
expect_failure "$install" --dry-run
grep -q 'Unexpected plugin origin' "$tmp/log"
echo 'Installer regression checks passed.'
