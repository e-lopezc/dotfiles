#!/usr/bin/env bash
# linux/bootstrap.sh — turn a bare EndeavourOS "No Desktop" install into the
# configured laptop. Safe to rerun: every step skips what is already in place.
#
# Run as your normal user from anywhere in the repo; it calls sudo itself.
# Reboot afterwards. Services are enabled but not started, because a full
# upgrade may replace the running kernel's modules, which Docker and zram need.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ME="$(id -un)"

step() { printf '\n==> %s\n' "$*"; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

# Write stdin to a root-owned file, only if the content differs.
put() {
    local dest="$1" tmp
    tmp="$(mktemp)"
    cat >"$tmp"
    if sudo cmp -s "$tmp" "$dest"; then
        echo "ok:     $dest"
    else
        sudo install -Dm644 "$tmp" "$dest"
        echo "wrote:  $dest"
    fi
    rm -f "$tmp"
}

[ "$(id -u)" -ne 0 ] || die "run as your normal user, not root"
command -v pacman >/dev/null || die "pacman not found: this is for Arch-based systems"

step "Packages"
# -Syu, never -Sy alone: Arch does not support partial upgrades.
mapfile -t packages < <(grep -oE '^[^#[:space:]]+' "$REPO/linux/packages.txt")
[ "${#packages[@]}" -gt 0 ] || die "no packages found in linux/packages.txt"
sudo pacman -Syu --needed "${packages[@]}"

step "zram swap"
put /etc/systemd/zram-generator.conf <<'EOF'
[zram0]
zram-size = ram / 2
compression-algorithm = zstd
EOF
# Arch kernels enable zswap by default. It would sit in front of zram and
# compress the same pages twice, so turn it off at boot.
put /etc/tmpfiles.d/disable-zswap.conf <<'EOF'
w /sys/module/zswap/parameters/enabled - - - - N
EOF

step "Services (start at next boot)"
# docker.socket, not docker.service: Docker starts on first use.
sudo systemctl enable \
    docker.socket \
    bluetooth.service \
    power-profiles-daemon.service \
    tailscaled.service

step "Docker group"
# Membership is equivalent to root on this machine. Accepted here because it is
# a single-user laptop and devbox needs Docker without sudo.
if id -nG "$ME" | grep -qw docker; then
    echo "ok:     $ME is already in the docker group"
else
    sudo usermod -aG docker "$ME"
    echo "added:  $ME to the docker group"
fi

step "Config links"
sh "$REPO/install.sh"

step "Done. Reboot, then see linux/INSTALL-t14.md for the manual steps."
