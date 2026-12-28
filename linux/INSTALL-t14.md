# Lean Sway install: ThinkPad T14 Gen 4 (Intel)

> **Status: ready for a first install.** The bootstrap and desktop were tested
> on a VM; anything that needs the real laptop is in the section 10 checklist.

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

Boot the USB (F12 at power-on) and stay in the live session. Nothing here
writes to the disk.

```sh
lspci -k | grep -A3 -E 'VGA|3D|Network'             # Intel graphics and Wi-Fi, drivers loaded
lsusb | grep -iE 'synaptics|goodix|fingerprint'     # fingerprint reader fitted?
sudo dmidecode -t memory | grep -E 'Size|Locator'   # two modules = dual-channel
cat /sys/power/mem_sleep                            # sleep modes on offer
lsblk -f                                            # what the install would erase
```

Results on this laptop (2026-12-28):

| Check | Result | Effect |
|---|---|---|
| Graphics | Iris Xe, no NVIDIA | None |
| Wi-Fi, Bluetooth | Intel AX211 | None |
| Memory | 2 x 16 GB | Dual-channel; zram gets about 16 GB |
| Fingerprint reader | Goodix `27c6:6594`, supported by libfprint | Left out for now: it needs extra PAM setup, and the keyring still needs the password |
| Sleep | `s2idle` only | No S3 to fall back to; see the suspend test in section 10 |

Also try speaker sound and the brightness keys before installing.

## 3. Firmware (BIOS) settings

Press F1 at power-on.

- **Secure Boot: off.** The EndeavourOS ISO doesn't boot with it on. The cost is
  that disk encryption protects the data, but nothing checks that the
  bootloader hasn't been tampered with.
- **BIOS update: after the install**, with `fwupdmgr` (section 9).

## 4. Installer choices

**This erases the whole disk.** Copy off anything you need first.

| Choice | Pick | Why |
|---|---|---|
| Install mode | Online | Needed for the "No Desktop" option |
| Keyboard | English (UK) | Matches `gb` in the Sway config; also used for the disk passphrase |
| Desktop | **No Desktop** | Sway and apps come from `packages.txt`, nothing else |
| Extra packages | **LTS kernel in addition** | The default kernel here; the mainline one is the fallback |
| Bootloader | systemd-boot | Simple text entries. GRUB would only add booting into btrfs snapshots |
| Partitioning | Erase disk | One system, no dual boot |
| Filesystem | btrfs | Allows snapshots later. **Nothing takes them yet** |
| Swap | None | `zram-generator` provides compressed swap in RAM. No hibernation |
| Encryption | On, long passphrase | A lost laptop shouldn't mean lost data. The installer defaults to LUKS1, which resists guessing less well than LUKS2 |
| Automatic login | Off | The login password also unlocks the keyring |

Save the disk passphrase in the password manager from another device before
rebooting. Without it the data can't be recovered.

## 5. First boot checks

Log in at the console. With no Ethernet, join Wi-Fi with `nmtui`.

```sh
systemctl is-active NetworkManager  # active
nmcli device status                 # Wi-Fi or Ethernet connected
lsblk -f                            # crypto_LUKS with btrfs inside
wpctl status                        # PipeWire is running and sees the speakers
```

Make LTS the default kernel:

```sh
sudo sed -i '/^default/d' /efi/loader/loader.conf
echo 'default *-lts.conf' | sudo tee -a /efi/loader/loader.conf
sudo bootctl list                   # an entry ending in -lts.conf is marked (default)
```

Pressing `d` in the boot menu stores a different default that overrides this
file.

## 6. Bootstrap the host

```sh
git clone https://github.com/e-lopezc/dotfiles.git ~/dotfiles
~/dotfiles/linux/bootstrap.sh
sudo reboot
```

[`bootstrap.sh`](bootstrap.sh) upgrades the system, installs `packages.txt`,
sets up zram swap (and turns zswap off), enables `docker.socket`, `bluetooth`,
`power-profiles-daemon` and `tailscaled`, adds you to the `docker` group,
unlocks the keyring at login, starts Sway at login and runs `install.sh`. Run it
as your normal user. It is safe to rerun.

Membership of the `docker` group is equivalent to root on this machine.

The reboot is required: the upgrade can replace the running kernel's modules,
so services are enabled but not started. Then check:

```sh
uname -r                                      # ends in -lts
swapon --show                                 # /dev/zram0, half of RAM
cat /sys/module/zswap/parameters/enabled      # N
docker version                                # client and server, without sudo
systemctl is-active tailscaled power-profiles-daemon bluetooth   # active
systemctl --failed                            # 0 loaded units
```

## 7. Desktop

There is no display manager. Log in at the console (tty1) and Sway starts by
itself; exiting Sway logs you out. If Sway fails to start, press Ctrl+Alt+F2 and
log in there for a plain shell.

The configs are already linked. Super takes the place of Option on the Mac:

| Keys | Action |
|---|---|
| Super+Return | Terminal (Ghostty, opens zsh) |
| Super+Space | App launcher |
| Super+H/J/K/L | Move focus; add Shift to move the window |
| Super+1 to 6 | Go to workspace; add Shift to take the window along |
| Super+F | Fullscreen |
| Super+Shift+Q | Close window |
| Super+Escape | Lock |
| Super+Shift+C | Reload the config |
| Super+Shift+E | Exit Sway |
| Print | Screenshot a region to the clipboard |

Terminal tabs and splits come from tmux, with the same keys as on the Mac. The
screen locks after 5 minutes idle and turns off after 10.

**Monitors:** kanshi starts but has no config until the real monitors are
known. With the dock connected, read their names and add profiles:

```sh
swaymsg -t get_outputs
```

## 8. devbox on Linux

Not needed for a working laptop, so it comes after the install. Still to do:
an SSH agent for `devbox --ssh`, `aws-vault` with the `pass` backend, and
building the image. See the [devbox README](../devbox/README.md).

## 9. Accounts and apps

Nothing here is scripted, because every step involves a secret or a login.

1. **Bitwarden:** sign in first; the other logins come from it.
2. **Firefox:** sign in to sync.
3. **Git identity:** `git config --global user.name` and `user.email`.
4. **GitHub:** make a new SSH key for this laptop instead of copying one, so a
   lost laptop means revoking one key and one `gh` login. `gh` offers to upload
   the key while it signs in through the browser.

   ```sh
   ssh-keygen -t ed25519                # set a passphrase
   gh auth login --git-protocol ssh --web
   gh auth status                       # signed in; token stored in the keyring, not a file
   ssh -T git@github.com                # greets you by username
   git -C ~/dotfiles remote set-url origin git@github.com:e-lopezc/dotfiles.git
   ```

5. **Tailscale:** `sudo tailscale up`, then `tailscale status`.
6. **Firmware:** on mains power, `fwupdmgr refresh && fwupdmgr update`.
7. **Claude Code:** `curl -fsSL https://claude.ai/install.sh | bash`
8. **Surfshark:** download a manual WireGuard config from their site. The file
   holds a private key, so delete it after importing. Check that Tailscale
   still works with the VPN up.

   ```sh
   nmcli connection import type wireguard file ./surfshark.conf
   nmcli connection modify surfshark connection.autoconnect no
   rm ./surfshark.conf
   ```

9. **Obsidian, Spotify:** sign in.
10. **Web apps**, no Linux client worth installing: Google Docs and Drive,
    Notion, WhatsApp, Claude.

Changing the login password later does **not** change the keyring password.
After that, the keyring stops unlocking at login.

## 10. Final checklist

- [ ] Suspend: close the lid on battery for 30 minutes. It wakes to the lock
      screen, Wi-Fi returns, and the battery has barely moved.
- [ ] Deep sleep: `cat /sys/power/suspend_stats/last_hw_sleep` is above 0
      after that suspend.
- [ ] Volume, mute, mic mute and brightness keys work.
- [ ] Waybar shows Wi-Fi and battery.
- [ ] Bluetooth headphones pair and play.
- [ ] External monitor works through the dock, and unplugging it brings the
      windows back.
- [ ] Screen sharing, camera and mic work in a browser call.
- [ ] Hardware video decoding: Firefox `about:support`, Media section.
- [ ] `powerprofilesctl set power-saver` works, then back to `balanced`.
- [ ] File picker in Firefox opens and is dark.
- [ ] Claude Code runs commands in bash: ask it to run `ps -p $$ -o comm=`.
- [ ] Both kernels boot: pick the mainline one once from the boot menu.

## 11. Known issues

- **Suspend may not reach deep sleep.** On the live USB, a two-minute suspend
  resumed fine but recorded no hardware sleep time. The USB system itself may
  be the cause. Retest with section 10 before changing anything.
- **No snapshots.** A bad update is handled by booting the other kernel,
  downgrading the package from pacman's cache, or reinstalling from this guide.
