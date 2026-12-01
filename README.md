# cachy-kexec

A fast `kexec` reboot helper script tailored for **CachyOS** and **Arch Linux**.

It lets you reboot directly into the currently running kernel (or its freshly updated version after `pacman -Syu`), or pick any installed kernel from a list — bypassing UEFI/BIOS firmware initialization while still performing a clean `systemd` shutdown (`systemctl kexec`).

## Features

- **Default to running kernel:** Automatically matches `uname -r` via `/usr/lib/modules/*/pkgbase`, including fallback branch detection when the running kernel has already been replaced on disk by `pacman -Syu`.
- **Multi-bootloader discovery:** Detects kernels and initramfs pairs across:
  - **Limine** (`<boot>/<machine-id>/<pkgbase>/{vmlinuz,initramfs}` when `limine.conf` is present)
  - **systemd-boot / GRUB / rEFInd** (`<boot>/vmlinuz-<pkgbase>` + `initramfs-<pkgbase>.img` / `booster-<pkgbase>.img`)
  - **BLS (`kernel-install`)** (`<boot>/<machine-id>/<kver>/{linux,initrd}`)
  - Automatically checks `/boot`, `/efi`, `/boot/efi`, and paths reported by `bootctl`.
- **Paired resolution:** Matches `vmlinuz` and `initramfs` from the same directory to avoid mixing current kernels with stale leftover files on shared ESPs.
- **Interactive & CLI selection:** Choose interactively with `fzf` (or a built-in Bash menu) via `-s`, or specify a kernel directly with `-k`.
- **COSMIC Desktop Panel Tray (`--tray`):** Docks a `StatusNotifierItem` icon into the COSMIC panel status area (next to the keyboard switcher, volume, etc.) with a native kernel list menu, single-instance lock, and `pkexec` elevation on click. Includes `--install-menu` and `--install-autostart` helpers.
- **Safe `systemd` shutdown:** Stages the kernel with `kexec -l` and triggers `systemctl kexec` so filesystems (including Btrfs) and services shut down cleanly.
- **Secure Boot & Lockdown diagnostics:** Reads UEFI Secure Boot state from `efivars` and `/sys/kernel/security/lockdown`, automatically enables `kexec_file_load` (`kexec -s`) when needed, and optionally checks whether `vmlinuz` carries a PE signature (via `sbverify`).
- **Built-in safe testing (`-t` / `--test`):** Loads the kernel into RAM, verifies `/sys/kernel/kexec_loaded == 1`, and immediately unloads it (`kexec -u`) without rebooting (can also be combined with `--tray -t`).
- **Clean cmdline handling:** Strips stale `BOOT_IMAGE=` and `initrd=` arguments from `/proc/cmdline` before passing parameters to the target kernel.

## Requirements

- `kexec-tools`
- `systemd`
- `bash` (4.0+)

### Optional dependencies

- `fzf`: interactive fuzzy selection menu in terminal (`-s`)
- `sbsigntools`: check PE signature status of `vmlinuz` under Secure Boot via `sbverify`
- For **`--tray` / `--cosmic-tray`** panel mode:
  - `python` + `python-gobject` + `gtk3` + `libayatana-appindicator` *(recommended GTK/DBusMenu backend for COSMIC)* **or** `python-pyqt6` / `pyside6`
  - `polkit`: graphical authentication prompt via `pkexec` (falls back to terminal + `sudo` if unavailable)
  - `libnotify`: desktop notifications via `notify-send`

Install on CachyOS / Arch Linux:

```bash
sudo pacman -S kexec-tools

# Optional CLI & Secure Boot helpers:
sudo pacman -S fzf sbsigntools

# Optional COSMIC panel tray backend:
sudo pacman -S python python-gobject gtk3 libayatana-appindicator
```

## Installation

### From AUR

Using `paru` or `yay`:

```bash
paru -S cachy-kexec
```

### From source

```bash
git clone https://github.com/<your-username>/cachy-kexec.git
cd cachy-kexec
sudo install -Dm755 cachy-kexec /usr/local/bin/cachy-kexec
```

Or using the included `Makefile`:

```bash
sudo make install
```

### GUI Menu & Autostart

To add **cachy-kexec Tray** (`cachy-kexec --tray`) to your COSMIC App Library / Launcher and/or login autostart (run as your regular user, **not** `sudo`):

```bash
cachy-kexec --install-menu
cachy-kexec --install-autostart
```

*(Optional)* Install the terminal-based interactive launcher (`cachy-kexec -s`) as well:

```bash
install -Dm644 contrib/cachy-kexec.desktop ~/.local/share/applications/cachy-kexec.desktop
```

## Usage

```text
Usage: cachy-kexec [OPTIONS]

Without arguments, performs a fast kexec reboot into the currently running kernel.

Options:
  -s, --select            Interactively select a kernel (fzf or menu)
  -k, --kernel <name>     Select a specific kernel (pkgbase or version, e.g. linux-cachyos-lts)
  -L, --list              List all detected kernels and resolved file paths
  -t, --test              Test loading the kernel into RAM (kexec -l), verify, and unload (no reboot)
      --tray, --cosmic-tray
                          Dock into the COSMIC desktop panel status area with a kernel menu
      --force-tray        Allow --tray outside COSMIC desktop (any DE with StatusNotifierItem)
      --install-menu      Add a 'cachy-kexec --tray' entry to the GUI application menu
      --remove-menu       Remove the 'cachy-kexec --tray' entry from the GUI application menu
      --install-autostart Add 'cachy-kexec --tray' to desktop autostart (~/.config/autostart)
      --remove-autostart  Remove 'cachy-kexec --tray' from desktop autostart
  -c, --cmdline "<args>"  Override kernel command line (default: cleaned /proc/cmdline)
  -f, --file-load         Force kexec_file_load syscall (kexec -s, required for Secure Boot)
  -n, --dry-run           Print commands without loading or rebooting
  -u, --unload            Unload any previously staged kexec kernel (kexec -u)
      --allow-no-initrd   Allow kexec without an initramfs (custom kernels only)
      --direct            Use 'kexec -e' directly instead of 'systemctl kexec' (UNSAFE)
  -h, --help              Show help message
```

### Examples

```bash
# List all discovered kernels, file paths, and Secure Boot / PE signature status
sudo cachy-kexec -L

# Preview commands without loading or rebooting
sudo cachy-kexec --dry-run

# Test staging the kernel in RAM and unloading it safely (no reboot)
sudo cachy-kexec -t
sudo cachy-kexec -t -s

# Fast reboot into the current (or updated) kernel branch
cachy-kexec

# Interactively pick a kernel and fast reboot
cachy-kexec -s

# Fast reboot directly into linux-cachyos-lts
cachy-kexec -k linux-cachyos-lts

# Dock into the COSMIC desktop panel (run as regular user, without sudo)
cachy-kexec --tray

# Test the COSMIC panel tray without actually rebooting when clicking a kernel
cachy-kexec --tray -t

# Add / remove GUI menu and autostart entries for the tray mode
cachy-kexec --install-menu
cachy-kexec --install-autostart
cachy-kexec --remove-menu
cachy-kexec --remove-autostart
```

## Caveats & Notes

- **Save your work first:** `systemctl kexec` shuts down your graphical session and restarts the system just like a regular reboot.
- **Run `--tray`, `--install-menu`, and `--install-autostart` without `sudo`:** The tray icon must connect to your desktop session D-Bus (`DBUS_SESSION_BUS_ADDRESS`). Privilege escalation happens via `pkexec` only when you click a kernel in the menu.
- **COSMIC Status Area:** Make sure the built-in **Notifications / Status Area** applet is enabled in your COSMIC panel settings so third-party `StatusNotifierItem` icons are visible.
- **Hardware / GPU drivers:** Because `kexec` skips UEFI/BIOS firmware hardware reset, some devices (most notably proprietary **NVIDIA** GPUs or certain Wi-Fi/Thunderbolt controllers) may occasionally fail to re-initialize cleanly after jumping kernels. AMD and Intel GPUs generally work well.
- **Secure Boot / Lockdown:** When Secure Boot or kernel lockdown is active, `kexec_file_load` (`-s`) requires the target `vmlinuz` image to be signed with a key trusted by the running kernel (UEFI `db`, MOK, or built-in keyring, e.g. via `sbctl`).
- **UKI images:** Pure Unified Kernel Images (`.efi` in `EFI/Linux/`) cannot be loaded directly with `kexec -l --initrd` without extracting the kernel/initrd first.

## License

MIT — see [LICENSE](LICENSE).
