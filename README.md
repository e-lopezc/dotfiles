# Dotfiles

Personal dotfiles for **macOS** (daily driver) and **Linux** (occasional use).

## Layout

Configs are split into shared and OS-specific folders:

| Path | Applies to | Symlinked to |
|------|-----------|--------------|
| `common/nvim/` | both | `~/.config/nvim` |
| `common/ghostty/config` | both | `~/.config/ghostty/config` |
| `common/tmux/tmux.conf` | both | `~/.tmux.conf` |
| `common/starship.toml` | Linux, devbox | `~/.config/starship.toml` |
| `macos/zshrc` | macOS | `~/.zshrc` |
| `macos/ghostty/os.conf` | macOS | `~/.config/ghostty/os.conf` |
| `linux/zshrc` | Linux | `~/.zshrc` |
| `linux/ghostty/os.conf` | Linux | `~/.config/ghostty/os.conf` |
| `linux/sway/config` | Linux | `~/.config/sway/config` |
| `linux/waybar/` | Linux | `~/.config/waybar/` |
| `linux/fuzzel/fuzzel.ini` | Linux | `~/.config/fuzzel/fuzzel.ini` |
| `linux/mako/config` | Linux | `~/.config/mako/config` |
| `linux/gtk-3.0/settings.ini` | Linux | `~/.config/gtk-3.0/settings.ini` |

The two shells differ on purpose: macOS uses **oh-my-zsh + spaceship**, Linux uses
**zinit + Starship**. On Linux the login shell stays bash, and Ghostty and tmux
open zsh. Neovim is shared across both.

## Install

```sh
git clone git@github.com:e-lopezc/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` detects the OS with `uname` and symlinks the shared + matching
OS-specific configs into place. Any existing real file at a target path is backed
up to `<path>.bak` first. Since the installed configs are symlinks, edits made in
this repo take effect immediately — no reinstall needed.
