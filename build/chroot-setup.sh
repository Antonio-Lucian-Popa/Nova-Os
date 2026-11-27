#!/bin/bash
# Runs INSIDE the Nova chroot during the build. Never run this on your own machine.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8 LANG=C.UTF-8 HOME=/root
N=/tmp/nova
V="${NOVA_VERSION:-0.1}"
SKIPPED=/var/log/nova-build-skipped.txt
: > "$SKIPPED"

log() { printf '\n\033[1;35m[nova:chroot]\033[0m %s\n' "$*"; }

# systemd-resolved turns /etc/resolv.conf into a symlink into /run; keep DNS working in the chroot.
set_dns() { rm -f /etc/resolv.conf; cp "$N/resolv.conf" /etc/resolv.conf; }

pkgs() { sed 's/#.*//' "$@" | tr -s ' \t\n' ' '; }

# Install a list in one go; if apt refuses, fall back to one-by-one and record what was skipped.
apt_install() {
  local flags="$1"; shift
  local list; list=$(pkgs "$@")
  set_dns
  # shellcheck disable=SC2086
  if ! apt-get install -y $flags $list; then
    log "bulk install failed, retrying package by package"
    for p in $list; do
      # shellcheck disable=SC2086
      apt-get install -y $flags "$p" || { echo "$p" >> "$SKIPPED"; log "SKIPPED $p"; }
    done
  fi
}

# ---------------------------------------------------------------- apt setup
log "APT sources"
set_dns
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d && chmod +x /usr/sbin/policy-rc.d
: > /etc/apt/sources.list
cat > /etc/apt/sources.list.d/ubuntu.sources <<'EOF'
Types: deb
URIs: http://archive.ubuntu.com/ubuntu/
Suites: noble noble-updates noble-backports
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: deb
URIs: http://security.ubuntu.com/ubuntu/
Suites: noble-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF

# Nova ships no snaps: everything is a real .deb.
cat > /etc/apt/preferences.d/nova-no-snap <<'EOF'
Package: snapd
Pin: release a=*
Pin-Priority: -10
EOF

echo nova > /etc/hostname
printf '127.0.0.1 localhost\n127.0.1.1 nova\n::1 localhost ip6-localhost ip6-loopback\n' > /etc/hosts

debconf-set-selections <<'EOF'
wireshark-common wireshark-common/install-setuid boolean true
macchanger macchanger/automatically_run boolean false
keyboard-configuration keyboard-configuration/layoutcode string us
tzdata tzdata/Areas select Etc
tzdata tzdata/Zones/Etc select UTC
EOF

apt-get update
apt-get -y upgrade

# ---------------------------------------------------------------- packages
log "Core system + kernel + live boot (casper)"
apt_install "--no-install-recommends" "$N/packages/00-system.list"
systemd-machine-id-setup || true
sed -i 's/^# *\(en_US.UTF-8\)/\1/; s/^# *\(ro_RO.UTF-8\)/\1/' /etc/locale.gen
locale-gen
update-locale LANG=en_US.UTF-8

log "Desktop: Nova Shell (KDE Plasma base)"
apt_install "" "$N/packages/10-desktop.list"

log "Firefox (.deb from Mozilla's official APT repo, no snap)"
set_dns
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o /etc/apt/keyrings/packages.mozilla.org.asc
echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" \
  > /etc/apt/sources.list.d/mozilla.list
cat > /etc/apt/preferences.d/nova-mozilla <<'EOF'
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000

Package: firefox*
Pin: release o=Ubuntu
Pin-Priority: -1
EOF
apt-get update
apt_install "" <(echo firefox)

log "Nova tooling dependencies"
apt_install "" "$N/packages/20-nova.list"

log "distrobox (pinned upstream release; Ubuntu's 1.7.0 cannot initialise current Kali images)"
DBX_VER=1.8.2.5
DBX_SHA=0c3bc4785ee3be3b89f93abb7cc0a9f60e56989e81319af140a4b60403b18f80
set_dns
curl -fsSL -o /tmp/distrobox.tgz "https://github.com/89luca89/distrobox/archive/refs/tags/$DBX_VER.tar.gz"
echo "$DBX_SHA  /tmp/distrobox.tgz" | sha256sum -c -
tar xzf /tmp/distrobox.tgz -C /tmp
( cd "/tmp/distrobox-$DBX_VER" && ./install --prefix /usr/local )
rm -rf /tmp/distrobox.tgz "/tmp/distrobox-$DBX_VER"
apt-get purge -y distrobox || true

log "Native security tools"
apt_install "" "$N/packages/30-pentest.list"

log "Hardware support (firmware, GPU, audio, printing, disks, Secure Boot)"
apt_install "" "$N/packages/40-hardware.list"

log "Everyday apps (media, office, app store)"
apt_install "" "$N/packages/50-apps.list"
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || \
  echo "flathub-remote" >> "$SKIPPED"

log "Nova Installer (Calamares)"
apt_install "" "$N/packages/60-installer.list"
# The installed system needs exactly one GRUB "flavour" package (it keeps GRUB updated on kernel
# upgrades). Which one depends on the target PC (BIOS or UEFI), so ship both; the installer picks.
install -d /var/lib/nova/installer-debs
( cd /var/lib/nova/installer-debs && apt-get download grub-pc grub-efi-amd64 grub-gfxpayload-lists )


# ---------------------------------------------------------------- Nova files
log "Installing Nova overlay"
cp -a "$N/overlay/." /
chmod 0755 /usr/local/bin/nova-*
chmod 0600 /etc/netplan/01-network-manager-all.yaml
ln -sf nova-ai /usr/local/bin/ai
ln -sf nova-arsenal /usr/local/bin/arsenal
ln -sf nova-ghost /usr/local/bin/ghost
ln -sf nova-engage /usr/local/bin/engage

log "Rendering artwork"
ART=/usr/share/nova/art
install -d /usr/share/backgrounds/nova /usr/share/icons/hicolor/scalable/apps /usr/share/pixmaps
rsvg-convert -w 3840 -h 2160 "$ART/wallpaper.svg" -o /usr/share/backgrounds/nova/nova-dark.png
cp "$ART/logo.svg"    /usr/share/icons/hicolor/scalable/apps/nova-logo.svg
cp "$ART/ai.svg"      /usr/share/icons/hicolor/scalable/apps/nova-ai.svg
cp "$ART/arsenal.svg" /usr/share/icons/hicolor/scalable/apps/nova-arsenal.svg
rsvg-convert -w 256 -h 256 "$ART/logo.svg" -o /usr/share/pixmaps/nova-logo.png
gtk-update-icon-cache -f /usr/share/icons/hicolor || true

log "Installer branding"
CB=/etc/calamares/branding/nova
install -d "$CB"
rsvg-convert -w 200 -h 200 "$ART/logo.svg" -o "$CB/logo.png"
rsvg-convert -w 64 -h 64 "$ART/logo.svg" -o "$CB/icon.png"
rsvg-convert -w 1280 -h 720 "$ART/wallpaper.svg" -o "$CB/welcome.png"
rsvg-convert -w 1920 -h 1080 "$ART/wallpaper.svg" -o "$ART/grub-bg.png"
chmod 0755 /usr/lib/nova/installer/* 2>/dev/null || true

log "Branding (os-release / issue, diverted so upgrades keep it)"
dpkg-divert --local --rename --divert /usr/lib/os-release.ubuntu --add /usr/lib/os-release
cat > /usr/lib/os-release <<EOF
PRETTY_NAME="Nova OS $V"
NAME="Nova OS"
VERSION_ID="$V"
VERSION="$V (Nebula)"
VERSION_CODENAME=noble
ID=nova
ID_LIKE="ubuntu debian"
UBUNTU_CODENAME=noble
LOGO=nova-logo
EOF
ln -sf ../usr/lib/os-release /etc/os-release
for f in /etc/issue /etc/issue.net; do
  dpkg-divert --local --rename --divert "$f.ubuntu" --add "$f"
done
printf 'Nova OS %s \\n \\l\n\n' "$V" > /etc/issue
printf 'Nova OS %s\n' "$V" > /etc/issue.net

log "Boot splash (Plymouth)"
P=/usr/share/plymouth/themes/nova
rsvg-convert -w 132 -h 132 "$ART/logo.svg" -o "$P/logo.png"
rsvg-convert -w 10 -h 10 "$ART/dot.svg" -o "$P/dot.png"
update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth "$P/nova.plymouth" 300
update-alternatives --set default.plymouth "$P/nova.plymouth"

log "Nova Shell artwork (wallpaper package, splash, login screen)"
WP=/usr/share/wallpapers/Nova/contents
install -d "$WP/images"
rsvg-convert -w 3840 -h 2160 "$ART/wallpaper.svg" -o "$WP/images/3840x2160.png"
rsvg-convert -w 1920 -h 1080 "$ART/wallpaper.svg" -o "$WP/images/1920x1080.png"
rsvg-convert -w 640 -h 360 "$ART/wallpaper.svg" -o "$WP/screenshot.png"
LNF=/usr/share/plasma/look-and-feel/org.nova.desktop/contents
install -d "$LNF/splash/images" "$LNF/previews"
rsvg-convert -w 256 -h 256 "$ART/logo.svg" -o "$LNF/splash/images/logo.png"
cp "$WP/screenshot.png" "$LNF/previews/preview.png"
cp "$WP/images/1920x1080.png" "$LNF/previews/fullscreenpreview.jpg"
SD=/usr/share/sddm/themes/nova
rsvg-convert -w 1920 -h 1080 "$ART/wallpaper.svg" -o "$SD/background.png"
rsvg-convert -w 128 -h 128 "$ART/logo.svg" -o "$SD/logo.png"
cp "$WP/screenshot.png" "$SD/preview.png"
# make the window title bar match the Nova colour scheme everywhere
cat /usr/share/color-schemes/Nova.colors >> /etc/xdg/kdeglobals

log "Shell: zsh by default for new users"
sed -i 's|^#\?DSHELL=.*|DSHELL=/bin/zsh|' /etc/adduser.conf
sed -i 's|^#\? *SHELL=.*|SHELL=/bin/zsh|' /etc/default/useradd

log "Live session user"
cat > /etc/casper.conf <<'EOF'
export USERNAME="nova"
export USERFULLNAME="Nova Live"
export HOST="nova"
export BUILD_SYSTEM="Ubuntu"
export FLAVOUR="Nova"
EOF

log "Services"
systemctl enable nova-apparmor.service
systemctl disable tor.service 2>/dev/null || true   # only nova-ghost starts Tor
rm -rf /var/cache/apparmor/*

log "Regenerating initramfs"
update-initramfs -u -k all

# ---------------------------------------------------------------- cleanup
log "Cleanup"
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* /root/.cache
rm -f /usr/sbin/policy-rc.d
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
ln -sf ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
log "chroot done ($(wc -l < "$SKIPPED") packages skipped)"
