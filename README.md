# README

`git clone --recursive https://github.com/EricKit/dotfiles.git ~/.dotfiles`

---

## Do for all

`~/.dotfiles/install.zsh`
Open VI: `:PlugInstall`
Install NVM and LTS Node


## Mac install FASD

brew install wyne/tap/fasder fzf
echo 'eval "$(fasder --init auto aliases)"' >> ~/.zshrc

## Do for Non-Mac

brew install zoxide
install fasd (different per OS)

---

## Hyper Setup - if using Hyper Terminal

fontFamily: '"Hack Nerd Font", Menlo, "DejaVu Sans Mono", Consolas, "Lucida Console", monospace',
plugins: ["hyper-material-theme", 'hypercwd', 'hyper-search', 'hyperline'],
