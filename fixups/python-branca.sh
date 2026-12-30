# The tests need python-nose, which no longer builds, and a browser driver.
sed -i -e '/^checkdepends=/d' -e '/^check() {/,/^}/d' PKGBUILD
! grep -q 'nose' PKGBUILD
