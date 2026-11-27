#!/usr/bin/env bash
# Runs inside the privileged build container (see ../build.sh).
# Pipeline: debootstrap -> chroot-setup.sh -> squashfs -> GRUB hybrid ISO (BIOS + UEFI).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

V="${NOVA_VERSION:-0.1}"
SRC=/nova
W=/work
CH=$W/chroot
IMG=$W/image
MIRROR=http://archive.ubuntu.com/ubuntu/
ISO=/out/nova-$V-amd64.iso

log() { printf '\n\033[1;35m[nova]\033[0m %s\n' "$*"; }

log "Installing build tools"
apt-get update -qq
apt-get install -y -qq debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin \
  grub-common mtools dosfstools librsvg2-bin >/dev/null

log "Bootstrapping Ubuntu 24.04 (noble) base"
mkdir -p "$CH" "$IMG/casper" "$IMG/boot/grub" "$IMG/.disk"
debootstrap --arch=amd64 --variant=minbase noble "$CH" "$MIRROR"

umount_all() {
  for m in run dev/pts dev sys/firmware sys proc; do umount -lf "$CH/$m" 2>/dev/null || true; done
}
trap umount_all EXIT
mount --bind /dev "$CH/dev"
mount --bind /dev/pts "$CH/dev/pts"
mount -t proc proc "$CH/proc"
mount -t sysfs sysfs "$CH/sys"
# hide the build host's firmware (EFI vars) so no package script can touch the host's boot setup
mount -t tmpfs tmpfs "$CH/sys/firmware"
mount -t tmpfs tmpfs "$CH/run"

log "Customising the system (chroot)"
mkdir -p "$CH/tmp/nova"
cp -a "$SRC/build/chroot-setup.sh" "$SRC/build/packages" "$SRC/overlay" "$CH/tmp/nova/"
cp -L /etc/resolv.conf "$CH/tmp/nova/resolv.conf"
chroot "$CH" /usr/bin/env NOVA_VERSION="$V" /bin/bash /tmp/nova/chroot-setup.sh
cp "$CH/var/log/nova-build-skipped.txt" "/out/skipped-packages.txt" 2>/dev/null || true
rm -rf "$CH/tmp/nova"
umount_all
trap - EXIT

log "Collecting kernel and initrd"
KVER=$(ls -1 "$CH/boot" | sed -n 's/^vmlinuz-//p' | sort -V | tail -1)
cp "$CH/boot/vmlinuz-$KVER" "$IMG/casper/vmlinuz"
cp "$CH/boot/initrd.img-$KVER" "$IMG/casper/initrd"

log "Writing manifest"
chroot "$CH" dpkg-query -W --showformat='${Package} ${Version}\n' > "$IMG/casper/filesystem.manifest"
cp "$IMG/casper/filesystem.manifest" /out/packages-manifest.txt

log "Compressing root filesystem (squashfs/zstd)"
mksquashfs "$CH" "$IMG/casper/filesystem.squashfs" -noappend -comp zstd -Xcompression-level 15 -b 1M \
  -wildcards -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*'
du -sx --block-size=1 "$CH" | cut -f1 | tr -d '\n' > "$IMG/casper/filesystem.size"

log "Boot menu"
echo "Nova OS $V \"Nebula\" - amd64 ($(date -u +%Y%m%d))" > "$IMG/.disk/info"
rsvg-convert -w 1920 -h 1080 "$SRC/overlay/usr/share/nova/art/wallpaper.svg" -o "$IMG/boot/grub/nova-bg.png"
sed "s/@VERSION@/$V/g" "$SRC/iso/boot/grub/grub.cfg" > "$IMG/boot/grub/grub.cfg"

log "Boot loaders: BIOS (GRUB) + UEFI with Secure Boot (Ubuntu's signed shim + GRUB)"
G=$IMG/boot/grub
mkdir -p "$G/i386-pc" "$G/x86_64-efi" "$G/fonts" "$IMG/EFI/boot"
cp /usr/lib/grub/i386-pc/*.mod /usr/lib/grub/i386-pc/*.lst "$G/i386-pc/"
cp /usr/lib/grub/x86_64-efi/*.mod /usr/lib/grub/x86_64-efi/*.lst "$G/x86_64-efi/"
cp /usr/share/grub/unicode.pf2 "$G/fonts/"
grub-mkimage -O i386-pc-eltorito -p /boot/grub -o "$G/i386-pc/eltorito.img" \
  biosdisk iso9660 part_msdos part_gpt normal search search_fs_file configfile linux echo test
pick() { for f in "$@"; do [ -e "$f" ] && { readlink -f "$f"; return; }; done; echo "missing: $*" >&2; return 1; }
SHIM=$(pick "$CH"/usr/lib/shim/shimx64.efi.signed.latest "$CH"/usr/lib/shim/shimx64.efi.signed)
MM=$(pick "$CH"/usr/lib/shim/mmx64.efi.signed "$CH"/usr/lib/shim/mmx64.efi)
GRUBEFI=$(pick "$CH"/usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed)
cp "$SHIM" "$IMG/EFI/boot/bootx64.efi"
cp "$MM" "$IMG/EFI/boot/mmx64.efi"
cp "$GRUBEFI" "$IMG/EFI/boot/grubx64.efi"
EFIIMG=$W/efiboot.img
rm -f "$EFIIMG"
mkfs.vfat -C -n NOVA_EFI "$EFIIMG" 10240 >/dev/null
mmd -i "$EFIIMG" ::/EFI ::/EFI/boot
mcopy -i "$EFIIMG" "$IMG/EFI/boot/bootx64.efi" "$IMG/EFI/boot/mmx64.efi" "$IMG/EFI/boot/grubx64.efi" ::/EFI/boot/

log "Checksums (md5sum.txt, used by the live system's integrity check)"
( cd "$IMG" && find . -type f ! -name md5sum.txt -print0 | sort -z | xargs -0 md5sum > md5sum.txt )

log "Creating hybrid ISO (USB/DVD, BIOS + UEFI + Secure Boot)"
# write to a temp file and rename: a VM still running the old ISO keeps working
rm -f "$ISO.tmp"
xorriso -as mkisofs -r -V "NOVA_${V//./_}" -o "$ISO.tmp" -J -joliet-long -l -iso-level 3 \
  --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img -partition_offset 16 --mbr-force-bootable \
  -append_partition 2 28732ac11ff8d211ba4b00a0c93ec93b "$EFIIMG" -appended_part_as_gpt \
  -iso_mbr_part_type a2a0d0ebe5b9334487c068b6b72699c7 \
  -c /boot.catalog \
  -b /boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
  -eltorito-alt-boot -e '--interval:appended_partition_2:::' -no-emul-boot \
  "$IMG"
mv -f "$ISO.tmp" "$ISO"
( cd /out && sha256sum "$(basename "$ISO")" > "$(basename "$ISO").sha256" )
chown -R "${HOST_UID:-1000}:${HOST_GID:-1000}" /out

log "Done: out/$(basename "$ISO") ($(du -h "$ISO" | cut -f1))"
