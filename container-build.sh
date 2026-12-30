#!/usr/bin/env bash
# Runs inside a throwaway archlinux:base-devel container.
#   container-build.sh <pkgname>     output lands in /out
set -euo pipefail
pkg=$1
cp /repo/makepkg-repo.conf /etc/makepkg.conf.d/zz-repo.conf
# our own repo, so packages can depend on each other. Read the build host's copy:
# GitHub can serve the previous database for a while after an upload.
if [[ -e /localrepo/jskier.db ]]; then
    pacman-key --init >/dev/null 2>&1
    pacman-key --add /localrepo/jskier.asc >/dev/null 2>&1
    pacman-key --lsign-key D4A834F581B0B3E796A93EDA769F338E117CB32F >/dev/null 2>&1
    printf '\n[jskier]\nSigLevel = Required\nServer = file:///localrepo\n' >> /etc/pacman.conf
fi
pacman -Syu --noconfirm --needed git ccache >/dev/null
useradd -m builder; echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder
chown builder /ccache
su builder -c "set -e
    export CCACHE_DIR=/ccache
    if [[ -d /repo/local/$pkg ]]; then cp -r /repo/local/$pkg /tmp/$pkg
    else git clone -q --depth 1 https://aur.archlinux.org/$pkg.git /tmp/$pkg; fi
    cd /tmp/$pkg
    [[ ! -f /repo/fixups/$pkg.sh ]] || bash -e /repo/fixups/$pkg.sh
    # keys the PKGBUILD names for source signatures
    ( source PKGBUILD; [[ \${#validpgpkeys[@]} -eq 0 ]] || gpg --keyserver keyserver.ubuntu.com --recv-keys \"\${validpgpkeys[@]}\" )
    PKGDEST=/tmp/out makepkg -s --noconfirm"
cp /tmp/out/*.pkg.tar.zst /out/
