# The build runs npm, which the AUR recipe does not list
grep -qE '^ *npm$' PKGBUILD || sed -i '/^makedepends=(/a\  npm' PKGBUILD
