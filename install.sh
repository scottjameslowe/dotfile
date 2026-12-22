#!/usr/bin/env bash
# Set up the terminal on Linux or WSL. Safe to run again: anything it replaces
# is moved to ~/.dotfile-backup/<timestamp>/ first, and finished steps are skipped.
#
#   ./install.sh            everything
#   ./install.sh --links    config links only (no downloads, no sudo)
#   ./install.sh --upgrade  everything, and re-download tools already installed

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
BACKUP="$HOME/.dotfile-backup/$(date +%Y%m%d-%H%M%S)"
MODE="${1:-all}"

say() { printf '\n== %s\n' "$*"; }
note() { printf '   %s\n' "$*"; }
is_wsl() { grep -qi microsoft /proc/version 2>/dev/null; }

# link <file in repo> <destination>: back up whatever is there, then symlink.
link() {
  local src="$REPO/$1" dst="$2"
  if [[ -L $dst && $(readlink "$dst") == "$src" ]]; then
    return
  fi
  if [[ -e $dst || -L $dst ]]; then
    mkdir -p "$BACKUP"
    mv "$dst" "$BACKUP/"
    note "backed up $dst"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  note "linked $dst"
}

# ------------------------------------------------------------- packages
install_packages() {
  say "Packages"
  local want=() pkg
  for pkg in vim tmux git curl ripgrep xz-utils; do
    case $pkg in
      ripgrep) command -v rg >/dev/null || want+=("$pkg") ;;
      xz-utils) command -v xz >/dev/null || want+=("$pkg") ;;
      *) command -v "$pkg" >/dev/null || want+=("$pkg") ;;
    esac
  done
  if [[ ${#want[@]} -eq 0 ]]; then
    note "all present"
    return
  fi
  if command -v apt-get >/dev/null; then
    sudo apt-get install -y "${want[@]}" ||
      note "could not install: ${want[*]} (run: sudo apt-get install -y ${want[*]})"
  else
    note "install with your package manager: ${want[*]}"
  fi
}

# ---------------------------------------------------------------- tools
# Single binaries from each project's latest GitHub release, into ~/.local/bin.
case "$(uname -m)" in
  x86_64) RUST_ARCH=x86_64 GO_ARCH=amd64 ALT_ARCH=x86_64 ;;
  aarch64 | arm64) RUST_ARCH=aarch64 GO_ARCH=arm64 ALT_ARCH=arm64 ;;
  *) RUST_ARCH=unknown GO_ARCH=unknown ALT_ARCH=unknown ;;
esac

# install_bin <binary> <owner/repo> <asset regex>...   first regex that matches wins
install_bin() {
  local name="$1" repo="$2" url="" assets re tmp found
  shift 2
  if [[ $MODE != --upgrade ]] && command -v "$name" >/dev/null; then
    note "$name present"
    return
  fi
  assets=$(curl -fsSL "https://api.github.com/repos/$repo/releases/latest" |
    grep -o '"browser_download_url": *"[^"]*"' | cut -d'"' -f4) || true
  for re in "$@"; do
    url=$(grep -E "$re" <<<"$assets" | head -1) || true
    [[ -n $url ]] && break
  done
  if [[ -z $url ]]; then
    note "$name: no download found for $(uname -m), skipped"
    return
  fi
  tmp=$(mktemp -d)
  curl -fsSL "$url" -o "$tmp/archive"
  tar -xf "$tmp/archive" -C "$tmp"
  found=$(find "$tmp" -type f -name "$name" | head -1)
  if [[ -z $found ]]; then
    note "$name: binary not found in $url, skipped"
  else
    install -m 755 "$found" "$BIN/$name"
    note "$name installed"
  fi
  rm -rf "$tmp"
}

install_tools() {
  say "Tools in $BIN"
  mkdir -p "$BIN"
  install_bin starship starship/starship "starship-${RUST_ARCH}-unknown-linux-musl\.tar\.gz$"
  install_bin fzf junegunn/fzf "fzf-[0-9.]+-linux_${GO_ARCH}\.tar\.gz$"
  install_bin zoxide ajeetdsouza/zoxide "${RUST_ARCH}-unknown-linux-musl\.tar\.gz$"
  install_bin delta dandavison/delta \
    "delta-[0-9.]+-${RUST_ARCH}-unknown-linux-musl\.tar\.gz$" \
    "delta-[0-9.]+-${RUST_ARCH}-unknown-linux-gnu\.tar\.gz$"
  install_bin lazydocker jesseduffield/lazydocker "lazydocker_[0-9.]+_Linux_${ALT_ARCH}\.tar\.gz$"
  install_bin k9s derailed/k9s "k9s_Linux_${GO_ARCH}\.tar\.gz$"
}

# ----------------------------------------------------------------- font
install_font() {
  say "Font"
  if is_wsl; then
    note "WSL: the font is installed on the Windows side (windows/install.ps1)"
    return
  fi
  if fc-list 2>/dev/null | grep -qi "JetBrainsMono Nerd"; then
    note "JetBrainsMono Nerd Font present"
    return
  fi
  local dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
  mkdir -p "$dir"
  curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz |
    tar -xJ -C "$dir"
  fc-cache -f "$dir"
  note "JetBrainsMono Nerd Font installed"
}

# ------------------------------------------------------------------ vim
install_vim_plugins() {
  say "Vim plugins"
  local dir="$REPO/vim/pack/plugins/start" plugin
  mkdir -p "$dir"
  for plugin in vim-airline/vim-airline preservim/nerdtree junegunn/fzf junegunn/fzf.vim; do
    if [[ -d $dir/${plugin#*/} ]]; then
      git -C "$dir/${plugin#*/}" pull -q --ff-only || note "${plugin#*/}: update failed"
    else
      git clone -q --depth 1 "https://github.com/$plugin" "$dir/${plugin#*/}"
      note "${plugin#*/} installed"
    fi
  done
  vim -es -u NONE -c "helptags ALL" -c q 2>/dev/null || true
}

# ---------------------------------------------------------------- links
install_links() {
  say "Config links"
  link vim "$HOME/.vim"
  if [[ -e $HOME/.vimrc || -L $HOME/.vimrc ]]; then
    # ~/.vim/vimrc is used only when ~/.vimrc is absent.
    mkdir -p "$BACKUP"
    mv "$HOME/.vimrc" "$BACKUP/"
    note "backed up ~/.vimrc"
  fi
  link tmux/tmux.conf "$HOME/.tmux.conf"
  link bash/inputrc "$HOME/.inputrc"
  link starship/starship.toml "$HOME/.config/starship.toml"
  if command -v ghostty >/dev/null || [[ -d $HOME/.config/ghostty ]]; then
    link ghostty/config "$HOME/.config/ghostty/config"
  fi

  local hook="[ -f \"$REPO/bash/bashrc\" ] && . \"$REPO/bash/bashrc\"  # dotfile"
  if ! grep -qF "$REPO/bash/bashrc" "$HOME/.bashrc" 2>/dev/null; then
    printf '\n%s\n' "$hook" >>"$HOME/.bashrc"
    note "added the dotfile line to ~/.bashrc"
  fi

  if ! git config --global --get-all include.path | grep -qxF "$REPO/git/gitconfig"; then
    git config --global --add include.path "$REPO/git/gitconfig"
    note "added git/gitconfig to ~/.gitconfig"
  fi

  if [[ ! -e $HOME/.bash_history_full && -f $HOME/.bash_history ]]; then
    cp "$HOME/.bash_history" "$HOME/.bash_history_full"
    note "seeded ~/.bash_history_full from ~/.bash_history"
  fi
}

# ------------------------------------------------------------- keyboard
install_keyboard() {
  say "CapsLock as Escape"
  if is_wsl; then
    note "WSL: set this in PowerToys on Windows (see README)"
    return
  fi
  if ! command -v gsettings >/dev/null; then
    note "no gsettings; set caps:escape in your desktop's keyboard options"
    return
  fi
  local cur
  cur=$(gsettings get org.gnome.desktop.input-sources xkb-options)
  if [[ $cur == *caps:escape* ]]; then
    note "already set"
  elif [[ $cur == "@as []" || $cur == "[]" ]]; then
    gsettings set org.gnome.desktop.input-sources xkb-options "['caps:escape']"
    note "set"
  else
    gsettings set org.gnome.desktop.input-sources xkb-options "${cur%]}, 'caps:escape']"
    note "set"
  fi
}

case $MODE in
  --links)
    install_links
    ;;
  all | --upgrade)
    install_packages
    install_tools
    install_font
    install_vim_plugins
    install_links
    install_keyboard
    ;;
  *)
    sed -n '2,7p' "$0"
    exit 1
    ;;
esac

say "Done. Open a new terminal to pick up the changes."
[[ -d $BACKUP ]] && note "replaced files are in $BACKUP"
exit 0
