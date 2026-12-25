#!/usr/bin/env bash
# Links every config in this repo into place. Safe to run again.
# Anything already there is moved to <name>.bak.<timestamp> first, unless it
# is a link or an exact copy of the repo file.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d%H%M%S)"
OS="$(uname -s)"

same() {
  if [ -d "$1" ]; then
    diff -rq "$1" "$2" >/dev/null 2>&1
  else
    cmp -s "$1" "$2"
  fi
}

# Links and exact copies of the repo file hold nothing worth keeping
retire() {
  local path="$1" copy="${2:-}"
  if [ -L "$path" ]; then
    rm "$path"
  elif [ ! -e "$path" ]; then
    return
  elif [ -n "$copy" ] && same "$path" "$copy"; then
    rm -r "$path"
  else
    mv "$path" "$path.bak.$STAMP"
    echo "backed up $path"
  fi
}

link() {
  local src="$REPO/$1" dest="$2"
  if [ "$(readlink "$dest" 2>/dev/null)" = "$src" ]; then
    return
  fi
  mkdir -p "$(dirname "$dest")"
  retire "$dest" "$src"
  ln -s "$src" "$dest"
  echo "linked    $dest"
}

clone() {
  [ -d "$2" ] || git clone --depth 1 "$1" "$2"
}

if [ "$OS" = "Darwin" ] && command -v brew >/dev/null; then
  brew bundle --no-upgrade --file "$REPO/macos/Brewfile" || echo "note: Homebrew could not install everything, see above"
elif command -v apt-get >/dev/null; then
  sudo apt-get update
  xargs sudo apt-get install -y < "$REPO/ubuntu/packages.txt"
  command -v starship >/dev/null || curl -sS https://starship.rs/install.sh | sh -s -- -y
  if ! fc-list | grep -qi "JetBrainsMono Nerd Font"; then
    echo "note: install the JetBrainsMono Nerd Font from https://www.nerdfonts.com/font-downloads"
  fi
  nvim_version="$(nvim --version | head -1 | grep -o '[0-9]*\.[0-9]*' | head -1)"
  if [ "$(printf '%s\n' "$nvim_version" 0.9 | sort -V | head -1)" != "0.9" ]; then
    echo "note: neovim $nvim_version is too old for LazyVim (needs 0.9+), install it from https://github.com/neovim/neovim/releases"
  fi
  command -v biome >/dev/null || echo "note: install Biome from https://biomejs.dev/guides/manual-installation, the Neovim config expects it on PATH"
fi

clone https://github.com/dracula/vim.git "$HOME/.vim/pack/themes/start/dracula"

link general/zsh/.zshrc             "$HOME/.zshrc"
link general/zsh/.zprofile          "$HOME/.zprofile"
# tmux reads ~/.tmux.conf as well, so the old Oh my tmux files have to go
retire "$HOME/.tmux.conf"
retire "$HOME/.tmux.conf.local"
# The whole folder, because tmux.conf looks for status.sh next to itself
link general/tmux                   "$HOME/.config/tmux"
link general/vim/.vimrc             "$HOME/.vimrc"
link general/nvim                   "$HOME/.config/nvim"
link general/git/ignore             "$HOME/.config/git/ignore"
link general/starship/starship.toml "$HOME/.config/starship.toml"
# Linked one by one because kitty keeps its own backups in that folder
link general/kitty/kitty.conf         "$HOME/.config/kitty/kitty.conf"
link general/kitty/current-theme.conf "$HOME/.config/kitty/current-theme.conf"
link general/alacritty/alacritty.toml "$HOME/.config/alacritty/alacritty.toml"
link general/ghostty/config.ghostty   "$HOME/.config/ghostty/config.ghostty"
# lazygit's folder depends on the OS, so ask lazygit where it is
if command -v lazygit >/dev/null; then
  link general/lazygit/config.yml "$(lazygit -cd)/config.yml"
fi

link general/claude/CLAUDE.md       "$HOME/.claude/CLAUDE.md"
# One link per skill, because Claude Code keeps its own synced skills in that folder
for skill in "$REPO"/general/claude/skills/*/; do
  name="$(basename "$skill")"
  link "general/claude/skills/$name" "$HOME/.claude/skills/$name"
done
# TEMPORARY: remove together with the script, see its header
link general/claude/hooks/tmux-progress-bar-temp-workaround.sh "$HOME/.claude/hooks/tmux-progress-bar-temp-workaround.sh"

# settings.json stays a real file because Claude Code rewrites it at runtime
if [ ! -e "$HOME/.claude/settings.json" ]; then
  mkdir -p "$HOME/.claude"
  cp "$REPO/general/claude/settings.json" "$HOME/.claude/settings.json"
  echo "copied    ~/.claude/settings.json"
fi

# ~/.gitconfig stays a real file because tools write machine-specific values into it
if ! git config --global --get-all include.path | grep -qx "$REPO/general/git/gitconfig"; then
  git config --global --add include.path "$REPO/general/git/gitconfig"
fi

case "$OS" in
  Darwin)
    link macos/borders/bordersrc        "$HOME/.config/borders/bordersrc"
    link macos/keybindings/DefaultKeyBinding.dict "$HOME/Library/KeyBindings/DefaultKeyBinding.dict"
    VSCODE="$HOME/Library/Application Support/Code/User"
    KEYS=macos
    ;;
  *)
    VSCODE="$HOME/.config/Code/User"
    # Linux uses the same ctrl/alt keys as Windows
    KEYS=windows
    ;;
esac
link general/vscode/settings.json    "$VSCODE/settings.json"
link "$KEYS/vscode/keybindings.json" "$VSCODE/keybindings.json"

if [ "$OS" != "Darwin" ] && command -v zsh >/dev/null && [ "$(basename "$SHELL")" != "zsh" ]; then
  chsh -s "$(command -v zsh)" && echo "default shell set to zsh, log out and back in"
fi

if [ ! -e "$HOME/.zshrc.local" ]; then
  echo 'export CODERABBIT_API_KEY=""' > "$HOME/.zshrc.local"
  chmod 600 "$HOME/.zshrc.local"
  echo "created   ~/.zshrc.local, put your CodeRabbit key in it"
fi
