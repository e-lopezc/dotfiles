# Lean Sway install: ThinkPad T14 Gen 4 (Intel)

> **Status: outline.** Sections marked _TODO (piece N)_ are filled in as the
> matching configs land in this repo.

EndeavourOS with no desktop environment, Sway on top, and a host that carries
only what has to touch hardware or host secrets. Every CLI tool for work lives
in [devbox](../devbox/README.md), so the laptop stays small and rebuilding it
is a package list plus one script.

**Principles**

- Official repos only, no AUR. Fewer third-party build scripts to trust, and
  fewer updates that can break.
- The installer does the tedious parts (partitioning, bootloader, network,
  audio, firmware). This guide only adds what was chosen on purpose.
- Every step ends with a check that proves it worked.

## 1. Verify the ISO

Check the checksum and the signature before writing the USB. A checksum from
the same mirror only proves the download wasn't corrupted; the GPG signature
proves it came from EndeavourOS.

```sh
shasum -a 512 -c EndeavourOS_<release>.iso.sha512sum            # expect: OK
gpg --recv-keys 8F43FC374CD4CEEA19CEE323E3D8752ACDF595A1         # or fetch over HTTPS from keys.openpgp.org
gpg --verify EndeavourOS_<release>.iso.sig EndeavourOS_<release>.iso   # expect: Good signature
```

Compare the key fingerprint with the one published on endeavouros.com before
trusting it.

## 2. Hardware checks (live USB)

The T14 Gen 4 ships in several configurations. Three of them change the plan:

```sh
lspci -k | grep -A3 -E 'VGA|3D|Network'             # Intel AX211 or Qualcomm NFA725A Wi-Fi; no NVIDIA expected
lsusb | grep -iE 'synaptics|goodix|fingerprint'     # fingerprint reader fitted? -> uncomment fprintd
sudo dmidecode -t memory | grep -E 'Size|Locator'   # dual-channel? Iris Xe needs it, else UHD
```

_TODO: record results and their effect here._

## 3. Firmware (BIOS) settings

_TODO:_ Secure Boot, sleep state, BIOS version before install.

## 4. Installer choices

| Choice | Pick | Why |
|---|---|---|
| Install mode | Online | Needed for the "No Desktop" option |
| Desktop | **No Desktop** | Sway and apps come from `packages.txt`, nothing else |
| Filesystem | btrfs | Snapshots to roll back a bad rolling update |
| Swap | None | `zram-generator` provides compressed swap in RAM |
| Encryption | _TODO: decide_ | Laptop: full-disk encryption is the default answer |
| Bootloader | _TODO: decide_ | systemd-boot is simpler; GRUB is needed to boot into btrfs snapshots |

## 5. First boot checks

```sh
systemctl status NetworkManager     # active (running)
nmcli device wifi list              # Wi-Fi sees networks
wpctl status                        # PipeWire is running and sees the speakers
```

## 6. Bootstrap the host

```sh
git clone https://github.com/e-lopezc/dotfiles.git ~/dotfiles
~/dotfiles/linux/bootstrap.sh
sudo reboot
```

[`bootstrap.sh`](bootstrap.sh) upgrades the system, installs `packages.txt`,
sets up zram swap (and turns zswap off), enables `docker.socket`, `bluetooth`,
`power-profiles-daemon` and `tailscaled`, adds you to the `docker` group and
runs `install.sh`. Run it as your normal user. It is safe to rerun.

The reboot is required: the upgrade can replace the running kernel's modules,
so services are enabled but not started. Then check:

```sh
swapon --show                                 # /dev/zram0, half of RAM
cat /sys/module/zswap/parameters/enabled      # N
docker version                                # client and server, without sudo
systemctl is-active tailscaled power-profiles-daemon bluetooth   # active
systemctl --failed                            # 0 loaded units
```

## 7. Desktop

_TODO (piece 2):_ Sway, Waybar, mako, fuzzel and kanshi configs. Sway starts
from the console login (no display manager). Keybindings mirror AeroSpace on
the Mac. Ghostty config splits into a shared base plus a small file per OS.
Tabs and splits come from tmux, with the same keys on both machines.

## 8. devbox on Linux

_TODO (piece 4):_ build the image, start an SSH agent as a user service so
`devbox --ssh` has a socket, and set up `aws-vault` with the `pass` backend.
Note: membership of the `docker` group is equivalent to root on this machine.
Rootless Podman would remove that and is a later change.

## 9. Post-install

_TODO:_

- `fwupdmgr refresh && fwupdmgr update`: Lenovo BIOS and firmware
- `sudo tailscale up`: homelab access and split DNS
- Surfshark: import its manual WireGuard config into NetworkManager instead of
  running the vendor client. Check it doesn't fight Tailscale over routes.
- Claude Code: native installer, not a package.
- Web apps (no Linux client worth installing): Google Docs/Drive, Notion,
  WhatsApp, Claude.

## 10. Final checklist

_TODO:_ suspend and resume, brightness and volume keys, external monitor via
dock, screen sharing in the browser, hardware video decode, battery profile
switch, `devbox --ssh` push to GitHub.

## 11. Known issues

_TODO:_ filled in from the install.
