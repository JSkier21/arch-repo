#!/usr/bin/env bash
# Build AUR packages that have a new version and publish them.
#   ./build.sh               everything in packages.txt
#   ./build.sh srm suricata  just these
#   FORCE=1 ./build.sh ...   rebuild even if the version is already published
# VCS (-git) packages are only rebuilt when the AUR version changes, or with FORCE=1.
set -uo pipefail
cd "$(dirname "$(readlink -f "$0")")"; . ./lib-publish.sh
CACHE=${XDG_CACHE_HOME:-$HOME/.cache}/arch-repo; mkdir -p "$CACHE/out" "$CACHE/ccache" "$CACHE/logs"
(( $# )) && pkgs=("$@") || mapfile -t pkgs < <(grep -vE '^\s*(#|$)' packages.txt)
db=$REPO_DIR/$REPO_NAME.db
published=$([[ -e $db ]] && bsdtar -tf "$db")
podman pull -q docker.io/library/archlinux:base-devel >/dev/null
failed=()
for p in "${pkgs[@]}"; do
    if [[ -f local/$p/PKGBUILD ]]; then   # our own recipe, not from the AUR
        info=$(cd "local/$p" && makepkg --printsrcinfo)
    else
        info=$(curl -fsS --retry 4 --retry-all-errors "https://aur.archlinux.org/cgit/aur.git/plain/.SRCINFO?h=$p") || { failed+=("$p (no .SRCINFO)"); continue; }
    fi
    ver=$(awk '$1=="epoch"{e=$3":"} $1=="pkgver"{v=$3} $1=="pkgrel"{r=$3} END{print e v"-"r}' <<<"$info")
    name=$(awk '$1=="pkgname"{print $3; exit}' <<<"$info")
    if [[ ${FORCE:-0} != 1 ]] && grep -qF "$name-$ver/" <<<"$published"; then echo "current  $p $ver"; continue; fi
    echo "building $p $ver"
    out=$CACHE/out/$p; rm -rf "$out"; mkdir -p "$out"
    if podman run --rm --timeout 7200 -v "$PWD:/repo:ro,z" -v "$REPO_DIR:/localrepo:ro,z" -v "$out:/out:z" -v "$CACHE/ccache:/ccache:z" \
            docker.io/library/archlinux:base-devel /repo/container-build.sh "$p" > "$CACHE/logs/$p.log" 2>&1 \
       && upload "$out"/*.pkg.tar.zst; then :; else failed+=("$p"); fi
done
if (( ${#failed[@]} )); then
    printf 'FAILED: %s\n' "${failed[@]}" >&2
    echo "logs: $CACHE/logs" >&2
    exit 1
fi
