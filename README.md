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
- **Safe `systemd` shutdown:** Stages the kernel with `kexec -l` and triggers `systemctl kexec` so filesystems (including Btrfs) and services shut down cleanly.
- **Secure Boot & Lockdown diagnostics:** Reads UEFI Secure Boot state from `efivars` and `/sys/kernel/security/lockdown`, automatically enables `kexec_file_load` (`kexec -s`) when needed, and optionally checks whether `vmlinuz` carries a PE signature (via `sbverify`).
- **Built-in safe testing (`-t` / `--test`):** Loads the kernel into RAM, verifies `/sys/kernel/kexec_loaded == 1`, and immediately unloads it (`kexec -u`) without rebooting.
- **Clean cmdline handling:** Strips stale `BOOT_IMAGE=` and `initrd=` arguments from `/proc/cmdline` before passing parameters to the target kernel.

## Requirements

- `kexec-tools`
- `systemd`
- `bash` (4.0+)
- `fzf` *(optional, for interactive fuzzy selection; falls back to a native Bash `select` menu)*
- `sbsigntools` *(optional, for checking PE signature status of `vmlinuz` under Secure Boot via `sbverify`)*

Install dependencies on CachyOS / Arch Linux:

```bash
sudo pacman -S kexec-tools
# Optional:
sudo pacman -S fzf sbsigntools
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

*(Optional)* Install the desktop entry to launch interactive `kexec` from your GUI application menu:

```bash
install -Dm644 contrib/cachy-kexec.desktop ~/.local/share/applications/cachy-kexec.desktop
```

## Usage

```text
Usage: cachy-kexec [OPTIONS]

Options:
  -s, --select            Interactively select a kernel (fzf or menu)
  -k, --kernel <name>     Select a specific kernel (pkgbase or version, e.g. linux-cachyos-lts)
  -L, --list              List all detected kernels and resolved file paths
  -t, --test              Test loading the kernel into RAM (kexec -l), verify, and unload (no reboot)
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
```

## Caveats & Notes

- **Save your work first:** `systemctl kexec` shuts down your graphical session and restarts the system just like a regular reboot.
- **Hardware / GPU drivers:** Because `kexec` skips UEFI/BIOS firmware hardware reset, some devices (most notably proprietary **NVIDIA** GPUs or certain Wi-Fi/Thunderbolt controllers) may occasionally fail to re-initialize cleanly after jumping kernels. AMD and Intel GPUs generally work well.
- **Secure Boot / Lockdown:** When Secure Boot or kernel lockdown is active, `kexec_file_load` (`-s`) requires the target `vmlinuz` image to be signed with a key trusted by the running kernel (UEFI `db`, MOK, or built-in keyring, e.g. via `sbctl`).
- **UKI images:** Pure Unified Kernel Images (`.efi` in `EFI/Linux/`) cannot be loaded directly with `kexec -l --initrd` without extracting the kernel/initrd first.

## License

MIT — see [LICENSE](LICENSE).
