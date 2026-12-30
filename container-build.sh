#!/usr/bin/env bash
# Runs inside a throwaway archlinux:base-devel container.
#   container-build.sh <pkgname>     output lands in /out
set -euo pipefail
pkg=$1; url=https://github.com/JSkier21/arch-repo/releases/download/x86_64
cp /repo/makepkg-repo.conf /etc/makepkg.conf.d/zz-repo.conf
# our own repo, so packages can depend on each other
if curl -fsSL "$url/jskier.asc" -o /tmp/key; then
    pacman-key --init >/dev/null 2>&1
    fpr=D4A834F581B0B3E796A93EDA769F338E117CB32F
    pacman-key --add /tmp/key >/dev/null 2>&1; pacman-key --lsign-key "$fpr" >/dev/null 2>&1
    printf '\n[jskier]\nSigLevel = Required\nServer = %s\n' "$url" >> /etc/pacman.conf
fi
pacman -Syu --noconfirm --needed git ccache >/dev/null
useradd -m builder; echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder
chown builder /ccache
su builder -c "set -e
    export CCACHE_DIR=/ccache
    git clone -q --depth 1 https://aur.archlinux.org/$pkg.git /tmp/$pkg
    cd /tmp/$pkg
    [[ ! -f /repo/fixups/$pkg.sh ]] || bash -e /repo/fixups/$pkg.sh
    # keys the PKGBUILD names for source signatures
    ( source PKGBUILD; [[ \${#validpgpkeys[@]} -eq 0 ]] || gpg --keyserver keyserver.ubuntu.com --recv-keys \"\${validpgpkeys[@]}\" )
    PKGDEST=/tmp/out makepkg -s --noconfirm"
cp /tmp/out/*.pkg.tar.zst /out/
