# Dotfiles

My Zsh, Vim and Git setup for macOS and interactive SSH sessions on Ubuntu and Debian. Ghostty runs on the Mac and supplies the fonts, icons and terminal colors.

## Install

Run these commands as your regular user on each machine you want to configure. Start with Bash and Git installed. The default checkout is `~/.dotfiles`. For another location, run `DOTFILES="$PWD" ./install.sh` from the checkout. Zsh follows the installed symlink to find its prompt.

```bash
git clone https://github.com/EricKit/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install.sh --dry-run
```

Review the preview, then choose a mode.

| Command | When to use it |
| --- | --- |
| `./install.sh` | Set up a workstation or server. Install packages and plugins, link the files, and offer to switch your login shell to Zsh. |
| `./install.sh --config-only` | Link the files and set up the local Git configuration on a machine that already has the tools you need. Works offline without sudo or prompts. |
| `./install.sh --non-interactive` | Install packages, plugins and links without prompts. Keep the login shell and skip creating a missing Git identity. |
| `./install.sh --help` | List all options. |

Add `--dry-run` to preview any mode without changing files or contacting package servers. For example, use `./install.sh --config-only --dry-run` on a shared server.

A full install needs network access and permission to install packages. On Ubuntu, enable [Universe](https://packages.ubuntu.com/en/jammy/zoxide) for packages such as zoxide. Unattended installs need any required privileges available without prompting. On Linux the installer uses `sudo -n` for regular users.

Start a new session or run `exec zsh` if Zsh is installed. On macOS, install Ghostty separately if you use it. Press **⌘ Shift ,** to reload its configuration, then open a new tab.

## Using the shell

| Shortcut | Action |
| --- | --- |
| Tab | Complete a name, trying exact case first. Use the arrow keys to navigate matches. |
| ↑ / ↓ | Search history for commands beginning with what you typed. |
| Ctrl-R | Search history with fzf, or use Zsh's incremental search without it. |
| Ctrl-T / Alt-C | Insert a file path or change directories with fzf. |
| ⌘ ← / ⌘ → | Move to the start or end of the line in Ghostty. |
| Ctrl-A / Ctrl-E | Move to the start or end of the line in Zsh. |

Each shell saves commands immediately but keeps its own active history. New sessions read up to 50,000 saved entries on that machine.

The [prompt](dots/home/zsh/prompt.zsh) shows the directory and Git branch. A `*` marks staged or unstaged changes to tracked files. The right side shows a Python virtual environment, background jobs, failed exit codes and commands that take at least three seconds.

### Over SSH

Run `ssh user@host` from Ghostty. Its SSH integration uses `xterm-256color` on the remote host. The Mac renders icons locally, so the server needs no font installation. The remote prompt shows `user@host` in yellow, or red for root. Run `PROMPT_GLYPHS=0` if icons appear as boxes in another terminal.

The shell configuration loads in interactive Zsh sessions. A command such as `ssh host 'my-script'` does not normally load `~/.zshrc`.

## What the installer manages

| Source | Destination |
| --- | --- |
| [Zsh](dots/home/zshrc) | `~/.zshrc` |
| [Vim](dots/home/vimrc) | `~/.vimrc` |
| [Shared Git defaults](dots/home/gitconfig) | `~/.gitconfig.defaults` |
| [Global ignores](dots/home/gitignore_global) | `~/.gitignore_global` |
| [File colors](dots/home/dircolors) | `~/.dircolors` |
| [Ghostty](dots/ghostty/config.ghostty) (macOS only) | `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty` |

**Git** reads shared defaults through a local, writable `~/.gitconfig`. The installer backs up the old file or symlink and preserves existing local settings after the defaults. Commands such as `git config --global user.email` write to the local file. The shared defaults include `~/.gitconfig.user` for private settings. Later entries in the local file take precedence.

The interactive installer prompts for a missing Git identity. You can also use the [example](dots/home/gitconfig.user.example). Commit metadata is public when you push to a public repository. To keep a personal email out of commits, set a public name and your GitHub noreply address in each checkout before committing. Verify the resulting identity locally with `git var GIT_AUTHOR_IDENT`.

**Vim** uses built-in syntax highlighting and terminal colors. It keeps backups, swap files and persistent undo under `~/.vim/`. No plugin manager or Node.js installation is required.

**Ghostty** uses Menlo at 14 pt, Material Darker and built-in symbols. File listings, completions and fzf use the terminal palette.

### Packages and plugins

Both platforms install Git, Vim, fzf, ripgrep, bat, zoxide, htop, ncdu and lnav.

- [macOS](install/macos.sh) uses the system Zsh and curl. The installer sets up Homebrew if missing and uses it for the shared tools plus coreutils, fd and watch.
- [Ubuntu and Debian](install/linux.sh) use APT for the shared tools plus Zsh, curl, CA certificates, less, fd-find and procps. Zsh provides `fd` and `bat` aliases when the commands are named `fdfind` and `batcat`.

A full install clones or updates zsh-autosuggestions and zsh-syntax-highlighting in `$XDG_DATA_HOME/zsh` (default `~/.local/share/zsh`). The shell also works without them.

## Update

```bash
cd ~/.dotfiles
git pull --ff-only
./install.sh --config-only --dry-run
```

Existing symlinks already point to the updated files. Run `./install.sh --config-only` for new links or `./install.sh` to refresh packages and plugins too. Restart Zsh and reopen Vim to load changes.

## Backups and recovery

The installer checks sources and destinations before installing packages. It leaves correct symlinks alone and stops on directory or special-file conflicts. Replaced files and symlinks move to a private timestamped directory under `~/.dotfiles-backup/`, preserving their paths relative to home.

If linking or verification fails, the installer attempts to restore the previous files. Package, login shell and identity changes remain in place. A later plugin failure leaves verified links intact. Check the final report, fix the reported problem and rerun the same command.

To restore an individual file manually, confirm that its current symlink points into this checkout. Remove only that symlink, then move the saved file back to its original path. Keep the checkout while any links still depend on it.


## Regression tests

Run `bash tests/install.sh` with Git available. The test uses temporary home directories and a checkout with spaces in its path. It covers preview, rollback, repeat installs, Git identity migration, isolation of global Git writes, SSH shell startup when Zsh is available, and rejection of unexpected plugin origins. It does not install packages.
