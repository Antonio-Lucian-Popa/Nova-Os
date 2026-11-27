# ✦ Nova OS

An operating system with its own desktop, **Nova Shell**, built on the stable foundation of **Ubuntu 24.04 LTS**
(compatible with everything that runs on Ubuntu). It ships cleanly integrated **Kali Linux tools** and a **local AI assistant**.

## Nova Shell (the desktop)

- Floating top bar: the ✦ launcher, workspaces, centered clock and system tray
- **Nova Dock**: a glass pill-shaped dock with smooth hover zoom and its own indicator: a glowing violet→cyan capsule and a halo under the active app
- **Spotlight** on the Super key: search apps and files and do quick math, centered on screen
- Nova color scheme (dark, violet/cyan), Papirus icons, Inter + JetBrains Mono fonts
- Borderless windows with centered titles, large shadows and blur
- Custom Nova login screen, animated startup splash, boot splash and Nova GRUB menu
- Konsole terminal with a Nova profile (zsh, autosuggestions, ✦ prompt)

Technically, Nova Shell is KDE Plasma 5.27, fully redesigned through the files in `overlay/` (look-and-feel `org.nova.desktop`, SDDM theme `nova`, color scheme `Nova`).

## What Nova has that Ubuntu / Kali don't

| Feature | What it does | Ubuntu | Kali |
|---|---|:-:|:-:|
| **Nova Arsenal** (`arsenal`) | Kali tools (Metasploit, Burp, nuclei…) run in an isolated Kali container. Their commands show up directly in your terminal and GUI apps appear in the menu. Kali packages can never break your system. | ✗ | ✗ |
| **Nova AI** (`ai`) | An **offline, private** AI assistant (Ollama) that **does things on your PC** when you ask (creates folders and projects, installs programs, finds files…). Risky commands ask for confirmation. Plus `ai cmd`, `ai explain`, `ai fix` | ✗ | ✗ |
| **Nova Ghost** (`ghost on`) | One switch for Tor + random MAC address + system proxy | ✗ | ✗ |
| **Engage** (`engage new x`) | Pentest/CTF workspaces: saved scans, session log, auto-generated report | ✗ | ✗ |
| Privacy by default | Random Wi-Fi MAC, IPv6 privacy, no snaps, no snap telemetry | ✗ | ✗ |
| Apps | LibreOffice, VLC, codecs, app store (Discover + Flathub), printers | ✓ | partial |
| Native tools | nmap, wireshark, sqlmap, hydra, john, hashcat, aircrack-ng, ffuf, radare2… straight from Ubuntu | partial | ✓ |
| **Nova Drivers** (`nova-drivers`) | Detects your graphics card and installs the official NVIDIA driver with Canonical-signed kernel modules (works with Secure Boot, no MOK keys). Also works on brand-new cards Ubuntu doesn't recognize yet (picks the newest "open" driver). The installer sets it up automatically when you're online | partial | ✗ |
| Nova Shell | Its own desktop: floating bar and dock, Spotlight, login, splash, custom colors and icons | ✗ | ✗ |

## Building the ISO

Only Docker is required (no sudo, nothing gets installed on your system):

```bash
./build.sh
```

Output: `out/nova-0.1-amd64.iso` (+ `.sha256`, package list, log). A build takes about 30–40 minutes.

## Testing in a virtual machine

**QEMU (fastest):**

```bash
qemu-system-x86_64 -enable-kvm -m 16G -smp 4 -cpu host -vga virtio -display gtk -cdrom out/nova-0.1-amd64.iso -boot d
```

**VirtualBox / VMware:** type *Ubuntu (64-bit)*, **16 GB RAM** (8 GB minimum), 4 CPUs, 40 GB disk, Video: VMSVGA with 128 MB video memory and **3D acceleration enabled** (for blur and animations). BIOS and EFI both work.

The live session logs in automatically as the user `nova`, with no password.

**Persistence (recommended):** add a second disk to the VM, formatted ext4 with the label `writable`. Nova then saves everything you install (Ollama, AI models, Kali) to it instead of RAM, and keeps it across reboots:

```bash
truncate -s 60G nova-persistence.img && mkfs.ext4 -L writable nova-persistence.img
```

The "Live, clean" boot menu entry starts without the saved changes.

## Installing on a PC

1. Write the ISO to a USB stick (8 GB minimum) with **balenaEtcher**, **Rufus** (DD mode) or `dd`.
2. Boot the PC from the stick. Works on BIOS and UEFI, **including with Secure Boot enabled**.
3. In the live session, double-click **Install Nova OS** (on the desktop or in the menu).
4. The installer asks for: language and time zone, keyboard, disk (erase, alongside Windows, or manual, with **optional encryption**), then your user and password.

The installer also sets up the NVIDIA driver automatically if you have an NVIDIA card and are connected to the internet. Otherwise, open **Nova Drivers** after installing.

After installation, the Nova boot menu is shown for 3 seconds so you can pick Windows if you dual-boot.

**Hardware supported out of the box:**
- **Intel / AMD:** graphics (OpenGL, Vulkan, video decoding).
- **NVIDIA:** with nouveau, or with the official driver installed by `nova-drivers`.
- **Wi-Fi and Bluetooth:** via linux-firmware.
- **Laptop audio:** Intel SOF.
- **Printers:** CUPS + HPLIP.
- **Scanners.**
- **Disks:** NTFS, exFAT, Btrfs, LUKS.

## First steps in Nova

```bash
ai setup                  # install the AI engine + a model (one time)
ai how do I scan the open ports on my network?
ai make a projects folder on the Desktop
ai cmd find files larger than 1GB
arsenal init core         # download Kali + Metasploit, SecLists, NetExec...
msfconsole                # runs straight from Kali
arsenal install web       # Burp Suite, ZAP, nuclei, subfinder...
ghost on                  # Tor + random MAC
engage new htb-box 10.10.10.5
engage scan 10.10.10.5
```

## Project layout

```
build.sh                    entry point (Docker)
build/inside.sh             debootstrap → squashfs → hybrid BIOS+UEFI ISO (Secure Boot)
build/chroot-setup.sh       package installation, branding, Nova Shell
build/packages/*.list       package lists
overlay/                    files copied into the system (tools, theme, installer, configs)
iso/boot/grub/grub.cfg      live boot menu
```

## Known limitations (v0.1)

- Arsenal tools that need root are run with `arsenal sudo <cmd>` (for example `arsenal sudo responder -I eth0`).
- Without a persistence disk, the live session keeps everything in RAM: the writable area is about half of the VM's RAM. Kali + Metasploit need ~4–5 GB, so give the VM 16 GB RAM. Arsenal checks free space first and warns you.
- `ID=nova` in `/etc/os-release` (with `ID_LIKE=ubuntu`). A few third-party scripts that strictly check for `ID=ubuntu` may refuse to run. `/etc/lsb-release` stays Ubuntu for compatibility.

Only use the security tools on systems you own or have written permission to test.

## Contributing

Contributions are welcome! See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Copyright (c) 2026 Antonio Lucian Popa.

Nova OS is licensed under the [PolyForm Noncommercial License 1.0.0](LICENSE): you can use, study, modify and share it for free for any **noncommercial** purpose, as long as you keep the copyright notice and credit. **Commercial use** (selling it, or using it in a paid product or service) requires written permission from the author.

The third-party software included in the built ISO (Ubuntu, Linux, KDE Plasma, Kali tools and others) keeps its own licenses. See [NOTICE](NOTICE).
