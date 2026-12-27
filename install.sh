#!/usr/bin/env sh
# install.sh — symlink dotfiles for the current OS.
#
# Shared configs (common/) are linked on every machine; OS-specific configs
# come from macos/ or linux/ depending on `uname`. Any existing *real* file
# or directory at a target path is backed up to "<path>.bak" before linking,
# so nothing is silently overwritten. Because targets are symlinks, edits made
# in this repo are live immediately.

set -e

DIR="$(cd "$(dirname "$0")" && pwd)"

link() {
    src="$1"
    dest="$2"
    if [ ! -e "$src" ]; then
        echo "skip (missing source): $src"
        return
    fi
    mkdir -p "$(dirname "$dest")"
    if [ -e "$dest" ] && [ ! -L "$dest" ]; then
        mv "$dest" "$dest.bak"
        echo "backup: $dest -> $dest.bak"
    fi
    ln -sfn "$src" "$dest"
    echo "link:   $dest -> $src"
}

# --- shared (all machines) ---
link "$DIR/common/nvim"      "$HOME/.config/nvim"
link "$DIR/common/ghostty/config" "$HOME/.config/ghostty/config"
link "$DIR/common/tmux/tmux.conf" "$HOME/.tmux.conf"
link "$DIR/devbox/bin/devbox" "$HOME/.local/bin/devbox"

# --- OS-specific ---
case "$(uname -s)" in
    Darwin)
        link "$DIR/macos/zshrc"          "$HOME/.zshrc"
        link "$DIR/macos/ghostty/os.conf" "$HOME/.config/ghostty/os.conf"
        ;;
    Linux)
        link "$DIR/linux/zshrc"       "$HOME/.zshrc"
        link "$DIR/linux/ghostty/os.conf" "$HOME/.config/ghostty/os.conf"
        link "$DIR/linux/sway/config" "$HOME/.config/sway/config"
        link "$DIR/linux/waybar/config.jsonc" "$HOME/.config/waybar/config.jsonc"
        link "$DIR/linux/waybar/style.css" "$HOME/.config/waybar/style.css"
        link "$DIR/linux/fuzzel/fuzzel.ini" "$HOME/.config/fuzzel/fuzzel.ini"
        link "$DIR/linux/mako/config" "$HOME/.config/mako/config"
        link "$DIR/linux/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
        link "$DIR/common/starship.toml" "$HOME/.config/starship.toml"
        ;;
    *)
        echo "unsupported OS: $(uname -s)" >&2
        exit 1
        ;;
esac

echo "done."
